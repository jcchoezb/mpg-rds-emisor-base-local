/****************************************************************************/
/*	Archivo:			pa_mpg_c_obtenercodent.sp                            */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                 */
/*	Servidor: 			AWS                                                  */
/*	Stored procedure:	pa_mpg_c_obtenercodent                               */
/*	Procesamiento:		BATCH                                                */
/*	Ult.ControlTarea:	GPR-6516                                             */
/*	Disenado por:		Iroute (Stalin Consuegra)                            */
/*	Fecha de escritura:	25/Ago/2025                                          */
/*	Ult.Referencia:		REF 1                                                */
/*****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/*****************************************************************************/
/*	PROPOSITO:	Obtiene el Código de Entidad (CODENT) a partir del Número    */
/*  de Tarjeta (PAN).  														 */
/*****************************************************************************/
/* MODIFICACIONES:                                                           */
/*****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                 */
/* 1    25/Ago/2025  Iroute (Stalin Consuegra)        GPR-6516               */
/* Creación inicial del SP corregido según estándares                        */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_obtenercodent`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_obtenercodent`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_obtenercodent`(
    IN e_numero_tarjeta VARCHAR(22), 
    OUT s_codent CHAR(4)            
)
BEGIN
    DECLARE v_mensaje TEXT;
    
    -- Manejo de errores obligatorio
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- SELECT con alias de tabla explícitos (Estándar)
    SELECT mpt.mp_codent 
    INTO s_codent
    FROM emi_t_medio_pago_tarjeta AS mpt
    WHERE mpt.mp_pan = e_numero_tarjeta
    LIMIT 1;

    -- Validación de existencia 
    IF s_codent IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe Código de Entidad asociado al Número de Tarjeta (PAN) proporcionado';
    END IF;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_obtenercodent` TO 'admin'@'%';