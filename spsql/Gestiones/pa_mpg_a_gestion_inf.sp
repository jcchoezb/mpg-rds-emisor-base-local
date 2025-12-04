/***********************************************************************/
/* Archivo:                   pa_mpg_a_gestion_inf.sql                 */
/* Motor de Base:             MYSQL                                    */
/* Base de datos:             DB_TC_ODS_EMI                            */
/* Aplicacion:                Migración CREDIMATIC                     */
/* Servidor:                  AWS                                      */
/* Stored procedure:          pa_mpg_a_gestion_inf                     */
/* Procesamiento:             BATCH                                    */
/* Ult.ControlTarea:          GPR-5610                                 */
/* Disenado por:              Iroute (Angel Zambrano)                  */
/* Fecha de escritura:        29/Ago/2025                              */
/* Ult.Referencia:            REF 1                                    */
/***********************************************************************/
/* IMPORTANTE                                                          */
/* "Este programa es parte de los paquetes bancarios propiedad de      */
/* BANCO BOLIVARIANO S.A.                                              */
/* Su uso no autorizado queda expresamente prohibido asi como          */
/* cualquier alteracion o agregado hecho por alguno de sus             */
/* usuarios sin el debido consentimiento por escrito de la             */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."     */
/***********************************************************************/
/* PROPOSITO: Complementa información de gestiones actualizando        */
/* cuenta y clave única en base a la tarjeta asociada                  */
/***********************************************************************/
/* MODIFICACIONES:                                                     */
/***********************************************************************/
/* REF FECHA      AUTOR              RATIONAL                          */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                        */
/*     Correción de nomenclatura, manejo de errores y estructura       */
/*     según estándares bancarios                                      */
/***********************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS `pa_mpg_a_gestion_inf`;
DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_a_gestion_inf`(IN e_fecha_proceso varchar(10))
BEGIN
    DECLARE v_fecha_proceso DATE DEFAULT NULL;
    DECLARE v_registros_actualizados INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetro de entrada
    IF e_fecha_proceso IS NULL OR TRIM(e_fecha_proceso) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fecha de proceso requerida';
    END IF;
    
    -- Convertir fecha de proceso
    SELECT STR_TO_DATE(e_fecha_proceso, '%Y-%m-%d') INTO v_fecha_proceso;
    
    IF v_fecha_proceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Formato de fecha inválido. Use YYYY-MM-DD';
    END IF;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    -- SET SQL_SAFE_UPDATES = 0;
    
    -- Actualizar información de gestiones usando JOIN
    UPDATE adq_t_gestiones_bb b
    INNER JOIN emi_t_medio_pago_tarjeta c ON b.ge_tarjeta = c.mp_pan
    SET b.ge_cuenta = c.mp_cuenta,
        b.ge_clave_unica = CONCAT_WS('', LEFT(c.mp_pan, 6), RIGHT(RPAD('000000000', 9, '0'), 9 - LENGTH(c.mp_cuenta)), c.mp_cuenta, RIGHT(RPAD('000', 3, '0'), 3 - LENGTH(RIGHT(LEFT(c.mp_pan, 11), 3))), RIGHT(LEFT(c.mp_pan, 11), 3), RIGHT(c.mp_pan, 4))
    WHERE b.ge_feproc = v_fecha_proceso;
    
    -- Obtener número de registros actualizados
    SELECT ROW_COUNT() INTO v_registros_actualizados;
    
    COMMIT;
    
    -- Retornar resultado    
    SELECT 'SUCCESS' AS s_status,
        CONCAT('Proceso completado. Registros actualizados: ', v_registros_actualizados) AS s_mensaje,
        v_registros_actualizados AS s_registros_actualizados,
        DATE_FORMAT(v_fecha_proceso, '%Y-%m-%d') AS s_fecha_procesada;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_a_gestion_inf` TO `admin`@`%`;