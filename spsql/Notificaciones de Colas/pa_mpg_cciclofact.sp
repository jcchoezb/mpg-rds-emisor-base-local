/************************************************************************/
/* Archivo:                   pa_mpg_cciclofact.sql                     */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_cciclofact                         */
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
/* PROPOSITO: Consulta información de ciclos de facturación             */
/* según tipo de proceso (A o B) para fechas específicas                */
/* incluyendo fechas de cierre y vencimiento                            */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                         */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_cciclofact`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_cciclofact`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_cciclofact`(
    IN e_tipo_proceso VARCHAR(2),
    IN e_fechaproceso DATE,
    IN e_dia INT
)
BEGIN
    DECLARE v_fecha_vencimiento DATE DEFAULT NULL;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        SELECT 
            'ERROR' AS s_status,
            'Error inesperado en la ejecución del procedimiento' AS s_mensaje,
            v_error_msg AS s_detalle_error;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetros obligatorios
    IF e_tipo_proceso IS NULL OR e_fechaproceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los parámetros e_tipo_proceso y e_fechaproceso son obligatorios';
    END IF;
    
    -- Validar tipo de proceso
    IF TRIM(e_tipo_proceso) NOT IN ('A', 'B') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de proceso no válido. Use ''A'' o ''B''';
    END IF;
    
    -- Procesar según tipo
    IF TRIM(e_tipo_proceso) = 'A' THEN
        -- Tipo A: Consulta básica de ciclo de facturación
        SELECT 
            a.s_cod_ciclo AS s_ciclo,
            DATE_FORMAT(fechaCierre.d_fecha, '%m/%d/%Y') AS s_fecha_cierre,
            DATE_FORMAT(fechaAntes.d_fecha, '%m/%d/%Y') AS s_fecha_anterior,
            DATE_FORMAT(fechadespues.d_fecha, '%m/%d/%Y') AS s_fecha_siguiente,
            DATE_FORMAT(fechatopepago.d_fecha, '%m/%d/%Y') AS s_fecha_pago,
            'SUCCESS' AS s_status,
            'Consulta de ciclo tipo A ejecutada correctamente' AS s_mensaje
        FROM emi_tc_ciclo_facturacion a
        INNER JOIN emi_ods_fecha fechaCierre ON fechaCierre.i_id_fecha = a.i_id_fec_cierre
        INNER JOIN emi_tc_ciclo_facturacion antes ON antes.i_mes_cierre = CASE 
                WHEN (a.i_mes_cierre - 1) = 0 THEN 12 
                ELSE (a.i_mes_cierre - 1) 
            END
            AND antes.i_anio_cierre = CASE 
                WHEN (a.i_mes_cierre - 1) = 0 THEN (a.i_anio_cierre - 1) 
                ELSE a.i_anio_cierre 
            END
            AND antes.s_cod_ciclo = a.s_cod_ciclo
        INNER JOIN emi_ods_fecha fechaAntes ON fechaAntes.i_id_fecha = antes.i_id_fec_cierre
        INNER JOIN emi_tc_ciclo_facturacion despues ON despues.i_mes_cierre = CASE 
                WHEN (a.i_mes_cierre + 1) = 13 THEN 1 
                ELSE (a.i_mes_cierre + 1) 
            END
            AND despues.i_anio_cierre = CASE 
                WHEN (a.i_mes_cierre + 1) = 13 THEN (a.i_anio_cierre + 1) 
                ELSE a.i_anio_cierre 
            END
            AND despues.s_cod_ciclo = a.s_cod_ciclo
        INNER JOIN emi_ods_fecha fechadespues ON fechadespues.i_id_fecha = despues.i_id_fec_cierre
        INNER JOIN emi_ods_fecha fechatopepago ON fechatopepago.i_id_fecha = a.i_id_fec_prox_pago
        WHERE fechaCierre.d_fecha = e_fechaproceso
        ORDER BY fechaCierre.d_fecha;
        
    ELSEIF TRIM(e_tipo_proceso) = 'B' THEN
        -- Validar parámetro específico para tipo B
        IF e_dia IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_dia es obligatorio para el tipo de proceso B';
        END IF;
        
        -- Calcular fecha de vencimiento
        SET v_fecha_vencimiento = DATE_ADD(e_fechaproceso, INTERVAL e_dia DAY);
        
        -- Tipo B: Consulta con fecha calculada
        SELECT 
            a.s_cod_ciclo AS s_ciclo,
            DATE_FORMAT(fechaCierre.d_fecha, '%m/%d/%Y') AS s_fecha_cierre,
            a.i_mes_cierre AS s_mes_cierre,
            DATE_FORMAT(fechaAntes.d_fecha, '%m/%d/%Y') AS s_fecha_anterior,
            DATE_FORMAT(v_fecha_vencimiento, '%m/%d/%Y') AS s_fecha_vencimiento,
            e_dia AS s_dias_agregados,
            'SUCCESS' AS s_status,
            'Consulta de ciclo tipo B ejecutada correctamente' AS s_mensaje
        FROM emi_tc_ciclo_facturacion a
        INNER JOIN emi_ods_fecha fechaCierre ON fechaCierre.i_id_fecha = a.i_id_fec_cierre
        INNER JOIN emi_tc_ciclo_facturacion antes ON antes.i_mes_cierre = CASE 
                WHEN (a.i_mes_cierre - 1) = 0 THEN 12 
                ELSE (a.i_mes_cierre - 1) 
            END
            AND antes.i_anio_cierre = CASE 
                WHEN (a.i_mes_cierre - 1) = 0 THEN (a.i_anio_cierre - 1) 
                ELSE a.i_anio_cierre 
            END
            AND antes.s_cod_ciclo = a.s_cod_ciclo
        INNER JOIN emi_ods_fecha fechaAntes ON fechaAntes.i_id_fecha = antes.i_id_fec_cierre
        WHERE fechaCierre.d_fecha = v_fecha_vencimiento
          AND a.s_cod_ciclo IN ('1', '2')
        ORDER BY fechaCierre.d_fecha;
    END IF;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_cciclofact` TO `admin`@`%`;