
/****************************************************************************/
/*	Archivo:			pa_mpg_c_obtener_identcli.sp                        */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_obtener_identcli                           */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6519                                            */
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
/*	Fecha de escritura:	25/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*						IMPORTANTE                                          */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	PROPOSITO:	Obtener el identificador de cliente ('p1_identcli') a partir*/
/*   del número de documento. 												*/
/****************************************************************************/
/*	MODIFICACIONES:                                                         */
/****************************************************************************/
/*	REF	FECHA		AUTOR		RATIONAL                                    */
/*	1	25/Ago/2025	Iroute (Stalin Consuegra)	GPR-6519                    */
/*	 	Creación inicial del SP 							                */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_obtener_identcli`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_obtener_identcli`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_obtener_identcli`(
    IN e_numdoc VARCHAR(22),
    OUT s_identcli VARCHAR(8)
)
BEGIN
    -- Declaración de variables para el manejo de errores (en línea separada)
    DECLARE v_mensaje TEXT;
    
    -- Handler de errores obligatorio
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica principal
    SELECT
        p1_identcli
    INTO
        s_identcli
    FROM
        emi_t_dato_comun_persona
    WHERE
        p1_numdoc = e_numdoc;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_obtener_identcli` TO 'admin'@'%';