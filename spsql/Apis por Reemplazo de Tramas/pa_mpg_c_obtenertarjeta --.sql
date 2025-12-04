
/****************************************************************************/
/*	Archivo:			pa_mpg_c_obtenertarjeta.sp                                */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                        */
/*	Servidor: 			AWS                                         */
/*	Stored procedure:	pa_mpg_c_obtenertarjeta                                           */
/*	Procesamiento:		BATCH                                        */
/*	Ult.ControlTarea:	GPR-6516                                      */
/*	Disenado por:		Iroute (Stalin Consuegra)                                             */
/*	Fecha de escritura:	25/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                             */
/****************************************************************************/
/*						IMPORTANTE                                          */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	PROPOSITO:	Obtiene el Número de Tarjeta (PAN) asociado a una Cuenta específica.  */
/****************************************************************************/
/* MODIFICACIONES:                                                         */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                             */
/* 1    25/Ago/2025  Iroute (Stalin Consuegra)        GPR-6516                        */
/* Creación inicial del SP                                            */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_obtenertarjeta`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_obtenertarjeta`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_obtenertarjeta`(
    IN e_numero_cuenta VARCHAR(12),
    OUT s_numero_tarjeta VARCHAR(22)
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
    SELECT mpt.mp_pan 
    INTO s_numero_tarjeta
    FROM emi_t_medio_pago_tarjeta AS mpt
    WHERE mpt.mp_cuenta = e_numero_cuenta
    LIMIT 1;

    -- Validación de existencia (Se asume que si no hay resultado, se devuelve NULL en s_numero_tarjeta)
    IF s_numero_tarjeta IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe PAN asociado a la cuenta proporcionada';
    END IF;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_obtenertarjeta` TO 'admin'@'%';