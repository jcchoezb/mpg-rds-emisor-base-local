/************************************************************************/
/* Archivo:                   pa_mpg_ccategoria.sql                     */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_ccategoria                         */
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
/* PROPOSITO: Consulta las categorias internas disponibles en el        */
/* sistema obteniendo su codigo, valor y descripcion desde la           */
/* tabla de parametros                                                  */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (L.Torres) GPR-5610                           */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_ccategoria`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_ccategoria`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_ccategoria`()
BEGIN
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    DECLARE v_status VARCHAR(20) DEFAULT 'SUCCESS';
    DECLARE v_mensaje VARCHAR(255) DEFAULT 'Consulta ejecutada correctamente';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        SET v_status = 'ERROR';
        SET v_mensaje = 'Error inesperado en la ejecución del procedimiento';
        SELECT 
            v_status as status,
            v_mensaje as mensaje,
            v_error_msg as detalle_error;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Consulta principal de categorias internas
    SELECT 
        pa.pa_nombre AS s_nombre,
        pa.pa_valor AS s_valor,
        pa.pa_descripcion AS s_descripcion,
        v_status AS s_status,
        v_mensaje AS s_mensaje
    FROM 
        adq_tc_m_parametros pa
    WHERE 
        pa.pa_parent = 'CAT_INTERNA'
        AND pa.pa_estado = 1
    ORDER BY 
        pa.pa_nombre;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_ccategoria` TO `admin`@`%`;