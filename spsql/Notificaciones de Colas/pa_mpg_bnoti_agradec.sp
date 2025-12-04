/************************************************************************/
/* Archivo:                   pa_mpg_bnoti_agradec.sql                  */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_bnoti_agradec                      */
/* Procesamiento:             BATCH                                     */
/* Ult.ControlTarea:          GPR-5610                                  */
/* Disenado por:              Iroute (Angel Zambrano)                   */
/* Fecha de escritura:        29/Ago/2025                               */
/* Ult.Referencia:            REF 1                                     */
/************************************************************************/
/* IMPORTANTE                                                           */
/* "Este programa es parte de los paquetes bancarios propiedad de       */
/* BANCO BOLIVARIANO S.A.                                               */
/* Su uso no autorizado queda expresamente prohibido asi como           */
/* cualquier alteracion o agregado hecho por alguno de sus              */
/* usuarios sin el debido consentimiento por escrito de la              */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."      */
/************************************************************************/
/* PROPOSITO: Procesa notificaciones de agradecimiento por pagos        */
/* realizados, generando información para envío de comunicaciones       */
/* a clientes que realizaron pagos                                      */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                         */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_bnoti_agradec`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_bnoti_agradec`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_bnoti_agradec`(
    IN e_fecha VARCHAR(10)
)
BEGIN
    DECLARE v_fecha_proceso DATETIME DEFAULT NULL;
    DECLARE v_id_fecha_proceso INT DEFAULT 0;
    DECLARE v_cod_transac INT DEFAULT 0;
    DECLARE v_num_bin_excluye INT DEFAULT 0;
    DECLARE v_registros_procesados INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        -- Limpiar tablas temporales
        DROP TEMPORARY TABLE IF EXISTS tmp_estados_excluidos;
        DROP TEMPORARY TABLE IF EXISTS tmp_pagos;
        DROP TEMPORARY TABLE IF EXISTS tmp_dato_agrp;
        DROP TEMPORARY TABLE IF EXISTS tmp_cliente;
        DROP TEMPORARY TABLE IF EXISTS tmp_tarjeta;
        DROP TEMPORARY TABLE IF EXISTS tmp_cartera;
        DROP TEMPORARY TABLE IF EXISTS tmp_max_fechas;
        SELECT 
            'ERROR' AS s_status,
            'Error inesperado en la ejecución del procedimiento' AS s_mensaje,
            v_error_msg AS s_detalle_error,
            0 AS s_registros_procesados;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetro de entrada
    IF e_fecha IS NULL OR TRIM(e_fecha) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_fecha es obligatorio';
    END IF;
    
    -- Convertir fecha de proceso
    SET v_fecha_proceso = STR_TO_DATE(e_fecha, '%Y-%m-%d');
    
    IF v_fecha_proceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Formato de fecha inválido. Use YYYY-MM-DD';
    END IF;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    -- Obtener ID de fecha de proceso
    SELECT f.i_id_fecha 
    INTO v_id_fecha_proceso 
    FROM emi_ods_fecha f
    WHERE f.d_fecha = v_fecha_proceso
    LIMIT 1;
    
    IF v_id_fecha_proceso = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fecha de proceso no encontrada en emi_ods_fecha';
    END IF;
    
    -- Obtener parámetros de configuración usando JOINs
    SELECT 
        COALESCE(CAST(p1.pa_valor AS SIGNED), 0) AS num_bin_excluye,
        COALESCE(CAST(p2.pa_valor AS SIGNED), 0) AS cod_transac
    INTO 
        v_num_bin_excluye,
        v_cod_transac
    FROM (SELECT 1 as dummy_id) d
    LEFT JOIN adq_tc_m_parametros p1 ON p1.pa_nombre = 'BinExclNotiAgradecPag'
    LEFT JOIN adq_tc_m_parametros p2 ON p2.pa_nombre = 'TipoFacPagos'
    LIMIT 1;
    
    -- Crear tablas temporales optimizadas
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_estados_excluidos (
        i_id_estado INT,
        PRIMARY KEY (i_id_estado)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE tmp_max_fechas (
        cuenta INT PRIMARY KEY,
        max_fecha INT
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_pagos (
        cuenta INT,
        monto DECIMAL(15,2),
        id_fec_proc INT,
        id_fec_tran INT,
        INDEX idx_cuenta_proc (cuenta, id_fec_proc)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_dato_agrp (
        cuenta INT PRIMARY KEY,
        numero_pago INT,
        monto_total DECIMAL(15,2),
        fec_tran DATE,
        fec_proc DATE,
        INDEX idx_cuenta (cuenta)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_cliente (
        cuenta INT PRIMARY KEY,
        identifica VARCHAR(20),
        tipo_identifica CHAR(1),
        INDEX idx_cuenta (cuenta)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_tarjeta (
        cuenta INT PRIMARY KEY,
        s_nom_plas1 VARCHAR(100),
        s_descripcion VARCHAR(100),
        INDEX idx_cuenta (cuenta)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_cartera (
        cuenta INT PRIMARY KEY,
        m_pago_min DECIMAL(15,2),
        m_sald_act_rot DECIMAL(15,2),
        m_sald_act_dif DECIMAL(15,2),
        m_sald_ant_rot DECIMAL(15,2),
        m_sum_creditos DECIMAL(15,2),
        d_fec_top_pag DATE,
        d_fecha DATE,
        INDEX idx_cuenta (cuenta)
    ) ENGINE=MEMORY;
    
    -- Insertar estados excluidos
    INSERT INTO tmp_estados_excluidos
    SELECT eb.eb_id_estado
    FROM emi_h_estado_ctatarj_bb eb
    INNER JOIN emi_tmp_parcat par ON par.s_valor = eb.eb_cod_estado_hist
    WHERE par.s_codigo = 'tcr_excl_noti_agra';
    
    -- Insertar pagos válidos
    INSERT INTO tmp_pagos
    SELECT DISTINCT
        tr.i_num_cuenta,
        tr.m_monto_trans,
        tr.i_id_fec_proc,
        tr.i_id_fec_tran
    FROM emi_transac_rotativas tr
    INNER JOIN emi_cuenta_cliente cc ON tr.i_num_cuenta = cc.i_num_cuenta
    INNER JOIN emi_ods_cliente cl ON cc.i_cod_cliente = cl.i_cod_cliente
    INNER JOIN emi_maestro_cartera_diaria cd ON tr.i_num_cuenta = cd.i_num_cuenta
        AND cd.i_id_fec_proceso = v_id_fecha_proceso
    LEFT JOIN tmp_estados_excluidos ex ON cc.i_id_estado = ex.i_id_estado
    INNER JOIN emi_tmp_parcat par ON par.s_codigo = 'CPAEX'
    WHERE tr.i_id_fec_proc = v_id_fecha_proceso
        AND tr.i_id_tip_trans = v_cod_transac
        AND tr.i_num_cuenta > 0
        AND cl.s_tipo_identifica IN ('C', 'P')
        AND ex.i_id_estado IS NULL
        AND cd.i_num_pagos_vcdos <= CAST(par.s_valor AS SIGNED);
    
    -- Obtener fechas máximas por cuenta
    INSERT INTO tmp_max_fechas 
    SELECT cuenta, MAX(id_fec_tran) 
    FROM tmp_pagos 
    GROUP BY cuenta;
    
    -- Agrupar datos de pagos
    INSERT INTO tmp_dato_agrp
    SELECT
        p.cuenta,
        COUNT(1) AS numero_pago,
        SUM(p.monto) AS monto_total,
        f.d_fecha AS fec_tran,
        v_fecha_proceso AS fec_proc
    FROM tmp_pagos p
    INNER JOIN tmp_max_fechas mf ON p.cuenta = mf.cuenta
    INNER JOIN emi_ods_fecha f ON f.i_id_fecha = mf.max_fecha
    GROUP BY p.cuenta, f.d_fecha;
    
    -- Insertar datos de cliente
    INSERT INTO tmp_cliente 
    SELECT agr.cuenta, cl.s_identifica, cl.s_tipo_identifica 
    FROM tmp_dato_agrp agr
    INNER JOIN emi_cuenta_cliente cc ON agr.cuenta = cc.i_num_cuenta
    INNER JOIN emi_ods_cliente cl ON cc.i_cod_cliente = cl.i_cod_cliente;
    
    -- Insertar datos de tarjeta
    INSERT INTO tmp_tarjeta 
    SELECT 
        agr.cuenta, 
        mp.mp_nombenred, 
        COALESCE(b.bp_descripcion, '') AS bp_descripcion
    FROM tmp_dato_agrp agr 
    INNER JOIN emi_t_medio_pago_tarjeta mp ON agr.cuenta = CAST(mp.mp_cuenta AS SIGNED)
    LEFT JOIN adq_tc_c_bin_propio b ON b.bp_s_num_bin = CAST(LEFT(mp.mp_pan, 6) AS UNSIGNED)
    WHERE mp.mp_calpart = 'TI';
    
    -- Insertar datos de cartera
    INSERT INTO tmp_cartera 
    SELECT 
        agr.cuenta, 
        cd.m_pago_min,
        cd.m_sald_act_rot,
        cd.m_sald_act_dif,
        cd.m_sald_ant_rot,
        cd.m_pag_mes + cd.m_cred_mes + cd.m_dev_mes AS m_sum_creditos,
        cd.d_fec_top_pag,
        fc.d_fecha
    FROM tmp_dato_agrp agr
    INNER JOIN emi_maestro_cartera_diaria cd ON agr.cuenta = cd.i_num_cuenta
        AND cd.i_id_fec_proceso = v_id_fecha_proceso
    INNER JOIN emi_ods_fecha fc ON cd.i_id_fec_cor_act = fc.i_id_fecha;
    
    -- Insertar resultado final
    INSERT INTO emi_noti_agradec_pago_inf (
        i_num_cuenta, s_identifica, s_tipo_identifica, s_nom_plas,
        s_descrip_bi, d_fecha_proceso, i_num_pago, m_monto,
        m_saldo_pm, m_saldo_rotativo, m_saldo_diferido,
        m_pago_contado, m_sum_credito,
        d_fec_top_pag, d_fec_corte, d_fecha_transac
    )
    SELECT
        agr.cuenta,
        cl.identifica,
        cl.tipo_identifica,
        tp.s_nom_plas1,
        tp.s_descripcion,
        agr.fec_proc,
        agr.numero_pago,
        agr.monto_total,
        cd.m_pago_min,
        cd.m_sald_act_rot,
        cd.m_sald_act_dif,
        cd.m_sald_ant_rot,
        cd.m_sum_creditos,
        cd.d_fec_top_pag,
        cd.d_fecha,
        agr.fec_tran
    FROM tmp_dato_agrp agr
    INNER JOIN tmp_cliente cl ON agr.cuenta = cl.cuenta
    INNER JOIN tmp_tarjeta tp ON agr.cuenta = tp.cuenta
    INNER JOIN tmp_cartera cd ON agr.cuenta = cd.cuenta;
    
    -- Obtener registros procesados
    SET v_registros_procesados = ROW_COUNT();
    
    -- Limpiar tablas auxiliares
    TRUNCATE TABLE emi_tmp_parcat;
    TRUNCATE TABLE emi_tcr_tmp_medio;
    
    -- Limpiar tablas temporales
    DROP TEMPORARY TABLE IF EXISTS tmp_estados_excluidos;
    DROP TEMPORARY TABLE IF EXISTS tmp_pagos;
    DROP TEMPORARY TABLE IF EXISTS tmp_dato_agrp;
    DROP TEMPORARY TABLE IF EXISTS tmp_cliente;
    DROP TEMPORARY TABLE IF EXISTS tmp_tarjeta;
    DROP TEMPORARY TABLE IF EXISTS tmp_max_fechas;
    DROP TEMPORARY TABLE IF EXISTS tmp_cartera;
    
    COMMIT;
    
    -- Retornar resultado
    SELECT 
        'SUCCESS' AS s_status,
        'Proceso de notificaciones de agradecimiento completado exitosamente' AS s_mensaje,
        e_fecha AS s_fecha_proceso,
        v_registros_procesados AS s_registros_procesados;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_bnoti_agradec` TO `admin`@`%`;