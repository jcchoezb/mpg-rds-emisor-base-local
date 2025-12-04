/****************************************************************************/
/*	Archivo:			pa_mpg_c_productos.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_productos                                  */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-5610                                            */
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
/*	PROPOSITO:	Consulta información de productos/tarjetas por PAN          */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         	RATIONAL                             */
/*  1    25/Ago/2025  Iroute (Stalin Consuegra)        GPR-5610             */
/*       Creación inicial del SP                                            */
/****************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_c_productos;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_c_productos;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_productos`(
    IN  e_mp_pan VARCHAR(22),
    OUT s_centalta CHAR(4),
    OUT s_clamon INT,
    OUT s_cuenta VARCHAR(12),
    OUT s_nomplastic VARCHAR(35)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_mensaje TEXT;
    
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;
    
    SELECT EXISTS(
        SELECT 1
        FROM emi_t_medio_pago_tarjeta
        WHERE mp_pan = e_mp_pan
    )
    INTO v_existe;
    
    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe registro para la tarjeta proporcionada';
    END IF;
    
    SELECT
        mp_centalta,
        mp_clamon,
        mp_cuenta,
        ta_nombenred
    INTO
        s_centalta,
        s_clamon,
        s_cuenta,
        s_nomplastic
    FROM emi_t_medio_pago_tarjeta
    LEFT JOIN emi_t_dato_adic_tarjeta
        ON ta_cuenta = mp_cuenta
    WHERE mp_pan = e_mp_pan;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_c_productos TO 'admin'@'%';