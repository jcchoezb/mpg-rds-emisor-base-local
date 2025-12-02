/****************************************************************************/
/*	Archivo:			pa_mpg_c_productos.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          	    */
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_c_productos                           		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute(Stalin Consuegra)                            */
/*	Fecha de escritura:	22/Sep/2025                                   		*/
/*	Ult.Referencia:		REF 1                                         		*/
/****************************************************************************/
/*				IMPORTANTE                                    				*/
/*	"Este programa es parte de los paquetes bancarios propiedad de        	*/
/*	BANCO BOLIVARIANO S.A.                                                	*/
/*	Su uso no autorizado queda expresamente prohibido asi como            	*/
/*	cualquier alteracion o agregado hecho por alguno de sus               	*/
/*	usuarios sin el debido consentimiento por escrito de la               	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."       	*/
/****************************************************************************/
/*				PROPOSITO:													*/
/*	Obtener los datos del medio de pago (centro de alta, moneda, cuenta  	*/
/*	y nombre de la plastic) a partir del PAN proporcionado. Se maneja      */
/*	explicitamente el caso "no encontrado" y se capturan errores con SIGNAL*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    22/Sep/2025  Iroute(Stalin Consuegra)      GPR-6546  				*/
/*	Creacion inicial del SP													*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_c_productos;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_c_productos;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `DB_TC_ODS_EMI`.`pa_mpg_c_productos`(
    IN  e_mp_pan VARCHAR(22),
    OUT s_centalta CHAR(4),
    OUT s_clamon INT,
    OUT s_cuenta VARCHAR(12),
    OUT s_nomplastic VARCHAR(35)
)
BEGIN
    -- Variables locales
    DECLARE v_mensaje VARCHAR(255);

    -- Handler para errores de ejecución
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Handler para "no encontrado"
    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        SET s_centalta = NULL;
        SET s_clamon = NULL;
        SET s_cuenta = NULL;
        SET s_nomplastic = NULL;
    END;

    -- Consulta principal con alias de tabla
    SELECT
        t.mp_centalta,
        t.mp_clamon,
        t.mp_cuenta,
        t.mp_nombenred
    INTO
        s_centalta,
        s_clamon,
        s_cuenta,
        s_nomplastic
    FROM
        emi_t_medio_pago_tarjeta t
    WHERE
        t.mp_pan = e_mp_pan
    LIMIT 1;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_c_productos TO 'admin'@'%';
