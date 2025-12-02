/****************************************************************************/
/*	Archivo:			pa_mpg_cdata_cli.sp                        			*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cdata_cli                           			*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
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
/*	Obtener los datos del cliente y su medio de pago (cuenta, centro de  	*/
/*	alta, código de entidad, número y tipo de documento) a partir del PAN   */
/*	proporcionado.                                                        	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    22/Sep/2025  Juan Carlos                Creación / Revisión 		*/
/*	Creaciòn inicial del SP													*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cdata_cli;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cdata_cli;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `DB_TC_ODS_EMI`.`pa_mpg_cdata_cli`(
    IN  e_numero_tarjeta VARCHAR(22),
    OUT s_numero_cuenta VARCHAR(12),
    OUT s_centalta VARCHAR(4),
    OUT s_codent VARCHAR(4),
    OUT s_numdoc VARCHAR(22),
    OUT s_tipdoc VARCHAR(3)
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
        SET s_numero_cuenta = NULL;
        SET s_centalta = NULL;
        SET s_codent = NULL;
        SET s_numdoc = NULL;
        SET s_tipdoc = NULL;
    END;

    -- Consulta principal con alias de tabla
    SELECT
        mt.mp_cuenta,
        mt.mp_centalta,
        mt.mp_codent,
        id.r1_numdoc,
        id.r1_tipdoc
    INTO
        s_numero_cuenta,
        s_centalta,
        s_codent,
        s_numdoc,
        s_tipdoc
    FROM
        emi_t_medio_pago_tarjeta mt
    LEFT JOIN 
        emi_t_cliente_doc_identif id
        ON id.r1_identcli = mt.mp_identcli
    WHERE
        mt.mp_pan = e_numero_tarjeta
    LIMIT 1;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cdata_cli TO 'admin'@'%';
