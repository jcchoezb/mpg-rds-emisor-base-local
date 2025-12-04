/************************************************************************/
/* Archivo:                   pa_mpg_balr_renov_tc.sql                  */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_balr_renov_tc                      */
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
/* PROPOSITO: Procesa alertas de renovación de tarjetas de              */
/* crédito basado en movimientos de inventario y genera                 */
/* información para notificaciones                                      */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                         */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_balr_renov_tc`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_balr_renov_tc`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_balr_renov_tc`(
    IN e_fecha VARCHAR(10)
)
BEGIN
    DECLARE v_fecha_proceso DATETIME DEFAULT NULL;
    DECLARE v_id_fecha_proceso INT DEFAULT 0;
    DECLARE v_registros_procesados INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    DECLARE v_fecha_dia DATE DEFAULT NULL;
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        -- Limpiar tablas temporales
        DROP TEMPORARY TABLE IF EXISTS tmp_t_mov_inventario;
        DROP TEMPORARY TABLE IF EXISTS tmp_t_bin_membresia;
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
    
    SET v_fecha_dia = DATE(v_fecha_proceso);
    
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
    
    -- Crear tablas temporales
    CREATE TEMPORARY TABLE tmp_t_mov_inventario (
        i_id_tarjeta INT,
        i_num_cuenta INT,
        i_cod_bod_act INT,
        i_cod_bod_ant INT,
        i_id_fec_proc INT,
        i_id_fec_mov INT,
        d_fec_mov DATE,
        s_motivo VARCHAR(50),
        s_mv_tipo VARCHAR(10),
        INDEX idx_tarjeta (i_id_tarjeta)
    ) ENGINE=MEMORY;
    
    CREATE TEMPORARY TABLE tmp_t_bin_membresia(
        s_bin_menbresia VARCHAR(6) NOT NULL,
        i_cod_pais INT NOT NULL,
        s_descripcion VARCHAR(100) NULL,
        INDEX idx_bin (s_bin_menbresia)
    ) ENGINE=MEMORY;
    
    -- Insertar movimientos de inventario para la fecha
    INSERT INTO tmp_t_mov_inventario (
        i_id_tarjeta,
        i_num_cuenta,
        i_cod_bod_act,
        i_cod_bod_ant,
        i_id_fec_proc,
        i_id_fec_mov,
        d_fec_mov,
        s_motivo,
        s_mv_tipo
    )
    SELECT
        m.i_id_tarjeta,
        m.i_num_cuenta,
        m.i_cod_bod_act,
        m.i_cod_bod_ant,
        m.i_id_fec_proc,
        m.i_id_fec_mov,
        m.d_fec_mov,
        m.s_motivo,
        m.s_mv_tipo
    FROM emi_mov_inventario m
    WHERE m.i_id_fec_mov = v_id_fecha_proceso;
    
    -- Insertar información de renovación de tarjetas
    INSERT INTO emi_noti_renov_tc_info (
        t_tipo_alerta,
        t_id_cuenta,
        t_id_tarjeta,
        t_tipo_tarjeta,
        t_nro_tarjeta,
        t_id_cliente,
        t_nombre_cliente,
        t_identificacion,
        t_tipo_identifica,
        t_tipo_mov,
        t_codigo_renov,
        t_motivo_renov,
        t_cod_bodega,
        t_bodega,
        t_id_fec_proc,
        t_fecha_envio,
        t_telefono,
        t_mail
    )
    SELECT
        CAST('' AS CHAR(5)) AS t_tipo_alerta,
        tm.i_num_cuenta AS t_id_cuenta,
        tm.i_id_tarjeta AS t_id_tarjeta,
        CAST('' AS CHAR(50)) AS t_tipo_tarjeta,
        p.s_tarj_unica AS t_nro_tarjeta,
        0 AS t_id_cliente,
        CAST('' AS CHAR(50)) AS t_nombre_cliente,
        CAST('' AS CHAR(20)) AS t_identificacion,
        CAST('' AS CHAR(2)) AS t_tipo_identifica,
        tm.s_motivo AS t_tipo_mov,
        c.s_codigo_banco AS t_codigo_renov,
        CAST('' AS CHAR(64)) AS t_motivo_renov,
        b.s_codigo_banco AS t_cod_bodega,
        b.s_descripcion_banco AS t_bodega,
        tm.i_id_fec_proc AS t_id_fec_proc,
        v_fecha_dia AS t_fecha_envio,
        CAST('' AS CHAR(20)) AS t_telefono,
        CAST('' AS CHAR(40)) AS t_mail
    FROM tmp_t_mov_inventario tm
    INNER JOIN (
        SELECT DISTINCT
            pa.i_id_tarjeta,
            pa.i_rzn_gen_pla,
            pa.s_tarj_unica,
            ROW_NUMBER() OVER (PARTITION BY pa.i_id_tarjeta ORDER BY pa.i_id_fec_impresion DESC) as rn
        FROM emi_platico_tarjeta pa
    ) p ON p.i_id_tarjeta = tm.i_id_tarjeta AND p.rn = 1
    INNER JOIN adq_tc_m_catalogos c ON c.s_codigo_banco = p.i_rzn_gen_pla
        AND c.s_nom_catalogo = 'RazonGenPlasCla'
    INNER JOIN adq_tc_m_catalogos b ON b.s_codigo_banco = tm.i_cod_bod_ant
        AND b.s_nom_catalogo = 'BODEGA_TDC';
    
    -- Obtener registros procesados
    SET v_registros_procesados = ROW_COUNT();
    
    -- Insertar información de BIN membresía
    INSERT INTO tmp_t_bin_membresia 
    SELECT bp.bp_bin_membresia, bp.bp_cod_pais, bp.bp_descripcion 
    FROM adq_tc_c_bin_propio bp 
    WHERE bp.bp_cod_pais = 125 
      AND bp.bp_bin_membresia != '';
    
    -- Actualizar tipo de tarjeta usando JOIN
    UPDATE emi_noti_renov_tc_info t
    INNER JOIN tmp_t_bin_membresia bin ON bin.s_bin_menbresia = LEFT(t.t_nro_tarjeta, 6)
    SET t.t_tipo_tarjeta = COALESCE(bin.s_descripcion, '')
    WHERE t.t_tipo_tarjeta = '' OR t.t_tipo_tarjeta IS NULL;
    
    -- Limpiar tablas temporales
    DROP TEMPORARY TABLE IF EXISTS tmp_t_mov_inventario;
    DROP TEMPORARY TABLE IF EXISTS tmp_t_bin_membresia;
    
    COMMIT;
    
    -- Retornar resultado
    SELECT 
        'SUCCESS' AS s_status,
        'Proceso de alertas de renovación completado exitosamente' AS s_mensaje,
        e_fecha AS s_fecha_proceso,
        v_registros_procesados AS s_registros_procesados;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_balr_renov_tc` TO `admin`@`%`;