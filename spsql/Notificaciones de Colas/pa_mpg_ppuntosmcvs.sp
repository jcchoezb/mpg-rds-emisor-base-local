/************************************************************************/
/* Archivo:                   pa_mpg_ppuntosmcvs.sql                    */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_ppuntosmcvs                        */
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
/* PROPOSITO: Procesa puntos acumulados por marca de tarjeta            */
/* (MASTERCARD/VISA) para una fecha específica, generando               */
/* información de notificación de puntos                                */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                         */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_ppuntosmcvs`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_ppuntosmcvs`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_ppuntosmcvs`(
    IN e_fechaproceso VARCHAR(10), 
    IN e_marca VARCHAR(10)
)
BEGIN
    DECLARE v_fecha_proceso DATE DEFAULT NULL;
    DECLARE v_bines_marca VARCHAR(500) DEFAULT '';
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    DECLARE v_registros_procesados INT DEFAULT 0;
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS PuntoGanados;
        SELECT 
            'ERROR' AS s_status,
            'Error inesperado en la ejecución del procedimiento' AS s_mensaje,
            v_error_msg AS s_detalle_error,
            0 AS s_registros_procesados;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetros de entrada
    IF e_fechaproceso IS NULL OR TRIM(e_fechaproceso) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_fechaproceso es obligatorio';
    END IF;
    
    IF e_marca IS NULL OR TRIM(e_marca) NOT IN ('MASTERCARD', 'VISA') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_marca es obligatorio y debe ser MASTERCARD o VISA';
    END IF;
    
    -- Convertir fecha de proceso
    SET v_fecha_proceso = STR_TO_DATE(e_fechaproceso, '%Y-%m-%d');
    
    IF v_fecha_proceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Formato de fecha inválido. Use YYYY-MM-DD';
    END IF;
    
    -- Obtener los bines de la marca específica usando JOIN
    SELECT p.pa_valor 
    INTO v_bines_marca
    FROM adq_tc_m_parametros p
    WHERE p.pa_nombre = TRIM(e_marca) COLLATE utf8mb4_general_ci
      AND p.pa_parent = 'NOTIFICACION_PUNTOS' COLLATE utf8mb4_general_ci
    LIMIT 1;
    
    IF v_bines_marca IS NULL OR TRIM(v_bines_marca) = '' THEN
        SET v_error_msg = 'No se encontraron bines para la marca especificada';
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END IF;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    -- Verificar existencia de tabla destino
    IF NOT EXISTS(
        SELECT 1 
        FROM information_schema.tables 
        WHERE table_name = 'emi_noti_puntos_gen_inf' 
          AND table_schema = DATABASE()
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La tabla emi_noti_puntos_gen_inf no existe. Ejecute primero el script de creación de tabla.';
    END IF;
    
    -- Limpiar datos previos para la fecha de proceso
    DELETE FROM emi_noti_puntos_gen_inf 
    WHERE i_fecha_proceso = v_fecha_proceso;
    
    -- Eliminar tabla temporal si existe
    DROP TEMPORARY TABLE IF EXISTS PuntoGanados;
    
    -- Crear tabla temporal con puntos ganados
    CREATE TEMPORARY TABLE PuntoGanados AS
    SELECT
        sp.sp_fecproces,
        sp.sp_cuenta,
        cc.i_cod_cliente,
        cc.s_num_bin AS Bin,
        sp.sp_pan AS tarjeta,
        SUM(sp.sp_generados) AS PuntosGenerados,
        SUM(sp.sp_ganados) AS PuntosGanados,
        bi.bp_marca,
        bi.bp_descripcion
    FROM emi_t_saldo_puntos sp
    INNER JOIN emi_cuenta_cliente cc ON cc.i_num_cuenta = sp.sp_cuenta
    INNER JOIN emi_tarjeta_propia tar ON cc.i_num_cuenta = tar.i_num_cuenta
                                      AND cc.i_num_bin = LEFT(tar.s_NumTarjeta, 6)
                                      AND tar.s_tipo_tarjeta = 'P'
    INNER JOIN emi_ods_fecha f ON f.d_fecha = STR_TO_DATE(sp.sp_fecproces, '%Y-%m-%d')
    INNER JOIN adq_tc_c_bin_propio bi ON bi.bp_num_bin = CAST(cc.s_num_bin AS SIGNED)
    WHERE f.d_fecha = v_fecha_proceso
      AND FIND_IN_SET(bi.bp_marca COLLATE utf8mb4_general_ci, v_bines_marca) > 0
      AND sp.sp_generados > 0
    GROUP BY
        sp.sp_fecproces,
        sp.sp_cuenta,
        cc.s_num_bin,
        sp.sp_pan,
        cc.i_cod_cliente,
        bi.bp_marca,
        bi.bp_descripcion;
    
    -- Insertar datos procesados en tabla principal
    INSERT INTO emi_noti_puntos_gen_inf (
        i_fecha_proceso,
        i_num_cuenta,
        i_cod_cliente,
        ente,
        tarjeta,
        s_num_bin,
        PuntosGenerados,
        PuntosGanados,
        nombres,
        apellidos,
        identificacion,
        tipo_identificacion,
        s_marca,
        s_descripcion,
        correo_electronico
    )
    SELECT
        pg.sp_fecproces,
        CAST(pg.sp_cuenta AS SIGNED),
        CAST(pg.i_cod_cliente AS SIGNED),
        pg.i_cod_cliente,
        CAST(pg.tarjeta AS CHAR(21)),
        CAST(pg.Bin AS CHAR(10)),
        CAST(pg.PuntosGenerados AS SIGNED),
        CAST(pg.PuntosGanados AS SIGNED),
        NULL AS nombres,
        NULL AS apellidos,
        CAST(cl.s_identifica AS CHAR(13)),
        CAST(cl.s_tipo_identifica AS CHAR(3)),
        CAST(pg.bp_marca AS CHAR(3)),
        pg.bp_descripcion,
        NULL AS correo_electronico
    FROM PuntoGanados pg
    INNER JOIN emi_ods_cliente cl ON pg.i_cod_cliente = cl.i_cod_cliente
    WHERE cl.s_tipo_identifica COLLATE utf8mb4_general_ci <> 'R'
      AND pg.PuntosGanados > 0
      AND pg.PuntosGanados != 0;
    
    -- Obtener registros procesados
    SET v_registros_procesados = ROW_COUNT();
    
    -- Limpiar registros con puntos cero (por seguridad)
    DELETE FROM emi_noti_puntos_gen_inf 
    WHERE PuntosGanados = 0;
    
    -- Limpiar tabla temporal
    DROP TEMPORARY TABLE PuntoGanados;
    
    -- Limpiar tabla auxiliar
    TRUNCATE TABLE emi_noti_puntos_dato_cliente;
    
    COMMIT;
    
    -- Retornar resultado
    SELECT
        'SUCCESS' AS s_status,
        'Proceso de extracción completado exitosamente' AS s_mensaje,
        e_fechaproceso AS s_fecha_proceso,
        v_registros_procesados AS s_registros_procesados,
        TRIM(e_marca) AS s_marca_procesada;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_ppuntosmcvs` TO `admin`@`%`;