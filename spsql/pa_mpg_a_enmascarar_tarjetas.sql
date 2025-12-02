/**********************************************************************
******/
/* Archivo:                   pa_mpg_a_enmascarar_tarjetas.sp           */
/* Motor de Base:             MYSQL                                 */
/* Base de datos:             DB_TC_ODS_EMI                         */
/* Aplicacion:                Migración CREDIMATIC                 */
/* Servidor:                  AWS                                   */
/* Stored procedure:          pa_mpg_a_enmascarar_tarjetas              */
/* Procesamiento:             BATCH                                */
/* Ult.ControlTarea:          GPR-5610                             */
/* Disenado por:              Iroute (Angel Zambrano)              */
/* Fecha de escritura:        29/Ago/2025                          */
/* Ult.Referencia:            REF 1                                */
/**********************************************************************
******/
/* IMPORTANTE                                                       */
/* "Este programa es parte de los paquetes bancarios propiedad de  */
/* BANCO BOLIVARIANO S.A.                                          */
/* Su uso no autorizado queda expresamente prohibido asi como      */
/* cualquier alteracion o agregado hecho por alguno de sus         */
/* usuarios sin el debido consentimiento por escrito de la         */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante." */
/**********************************************************************
******/
/* PROPOSITO: Enmascarar números de tarjeta en gestiones para      */
/* una fecha de proceso específica utilizando parámetros de        */
/* configuración del sistema                                       */
/**********************************************************************
******/
/* MODIFICACIONES:                                                  */
/**********************************************************************
******/
/* REF FECHA      AUTOR              RATIONAL                      */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                     */
/*     Correción de nomenclatura, manejo de errores y estructura  */
/*     según estándares bancarios                                  */
/**********************************************************************
******/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS `pa_mpg_a_enmascarar_tarjetas`;
DROP PROCEDURE IF EXISTS `db_tc_ods_emi`.`pa_mpg_a_enmascarar_tarjetas`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_a_enmascarar_tarjetas`(
    IN e_fecha_proceso VARCHAR(10)
)
BEGIN
    DECLARE v_char_mask CHAR(1) DEFAULT 'X';
    DECLARE v_num_mask INT DEFAULT 6;
    DECLARE v_num_bin INT DEFAULT 8;
    DECLARE v_fecha_proceso DATE DEFAULT NULL;
    DECLARE v_registros_actualizados INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    DECLARE v_mensaje VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET v_mensaje = 'Error inesperado en la ejecución del procedimiento';
        SELECT 
            'ERROR' AS s_status,
            v_mensaje AS s_mensaje,
            v_error_msg AS s_detalle_error,
            0 AS s_registros_actualizados;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetro de entrada
    IF e_fecha_proceso IS NULL OR TRIM(e_fecha_proceso) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fecha de proceso requerida';
    END IF;
    
    -- Convertir fecha de proceso
    SET v_fecha_proceso = STR_TO_DATE(e_fecha_proceso, '%Y-%m-%d');
    
    IF v_fecha_proceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Formato de fecha inválido. Use YYYY-MM-DD';
    END IF;
    
    -- Cargar parámetros de enmascaramiento usando JOINs
    SELECT 
        COALESCE(p1.pa_valor, 'X') AS char_mask,
        COALESCE(CAST(p2.pa_valor AS UNSIGNED), 6) AS num_mask,
        COALESCE(CAST(p3.pa_valor AS UNSIGNED), 8) AS num_bin
    INTO 
        v_char_mask,
        v_num_mask,
        v_num_bin
    FROM (SELECT 1 as dummy_id) d
    LEFT JOIN adq_tc_m_parametros p1 ON p1.pa_nombre = 'CHARMASK'
    LEFT JOIN adq_tc_m_parametros p2 ON p2.pa_nombre = 'NUMMASK'
    LEFT JOIN adq_tc_m_parametros p3 ON p3.pa_nombre = 'NUMBIN'
    LIMIT 1;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    SET SQL_SAFE_UPDATES = 0;
    
    -- Enmascarar tarjetas en gestiones
    UPDATE adq_t_gestiones_bb 
    SET ge_tarjeta = fn_enmascarar(1, v_char_mask, v_num_mask, v_num_bin, ge_tarjeta)
    WHERE ge_feproc = v_fecha_proceso
      AND ge_tarjeta IS NOT NULL
      AND TRIM(ge_tarjeta) != '';
    
    -- Obtener número de registros actualizados
    SET v_registros_actualizados = ROW_COUNT();
    
    SET SQL_SAFE_UPDATES = 1;
    
    COMMIT;
    
    -- Retornar resultado
    SET v_mensaje = CONCAT('Enmascaramiento completado. Registros actualizados: ', v_registros_actualizados);
    
    SELECT 
        'SUCCESS' AS s_status,
        v_mensaje AS s_mensaje,
        v_registros_actualizados AS s_registros_actualizados,
        DATE_FORMAT(v_fecha_proceso, '%Y-%m-%d') AS s_fecha_procesada,
        v_char_mask AS s_char_mask_usado,
        v_num_mask AS s_num_mask_usado,
        v_num_bin AS s_num_bin_usado;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_a_enmascarar_tarjetas` TO `admin`@`%`;