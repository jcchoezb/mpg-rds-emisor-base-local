/****************************************************************************/
/*	Archivo:			pa_mpg_c_datacli.sp                                 */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_datacli                                    */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6520                                            */
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
/*	Fecha de escritura:	25/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*						IMPORTANTE                                          */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	PROPOSITO:	Consulta datos de la cuenta y la identificación del cliente */
/*  asociados a un Número de Tarjeta (PAN).                                 */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025  Iroute (Stalin Consuegra)        GPR-6520              */
/* Creación inicial del SP                                                  */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_datacli`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_datacli`;

DELIMITER ;;


CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_datacli`(
    IN e_pan VARCHAR(22),
    OUT s_cuenta VARCHAR(12),
    OUT s_centalta VARCHAR(4),
    OUT s_codent VARCHAR(4),
    OUT s_numdoc VARCHAR(22),
    OUT s_tipdoc VARCHAR(3)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_mensaje TEXT;
 
    -- Handler para cualquier error SQL (Alineado al estandar)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;
 
    -- Verificar existencia usando SELECT 1 (Estándar)
    SELECT 1
    INTO v_existe
    FROM emi_t_medio_pago_tarjeta AS mt
    WHERE mt.mp_pan = e_pan
    LIMIT 1;
 
    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe registro para la tarjeta proporcionada';
    END IF;
 
    -- Obtener datos con alias explícitos y JOIN estructurado (Estándar)
    SELECT
        mt.mp_cuenta,
        mt.mp_centalta,
        mt.mp_codent,
        id.r1_numdoc,
        id.r1_tipdoc
    INTO
        s_cuenta,
        s_centalta,
        s_codent,
        s_numdoc,
        s_tipdoc
    FROM emi_t_medio_pago_tarjeta AS mt
    LEFT JOIN emi_t_cliente_doc_identif AS id
        ON id.r1_identcli = mt.mp_identcli
    WHERE mt.mp_pan = e_pan
    LIMIT 1;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_datacli` TO 'admin'@'%';