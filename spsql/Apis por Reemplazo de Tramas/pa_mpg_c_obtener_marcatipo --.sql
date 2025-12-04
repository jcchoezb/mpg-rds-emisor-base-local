/****************************************************************************/
/*	Archivo:			pa_mpg_c_obtener_marcatipo.sp                       */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_obtener_marcatipo                          */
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
/*	PROPOSITO:	Obtener el código de marca y el indicador de tipo de        */
/* tarjeta para un BIN específico.                                          */
/****************************************************************************/
/*	MODIFICACIONES:                                                         */
/****************************************************************************/
/*	REF	FECHA		AUTOR		RATIONAL                                    */
/*	1	25/Ago/2025	Iroute (Stalin Consuegra)	GPR-6519                    */
/*	 	Creación inicial del SP                                             */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_obtener_marcatipo`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_obtener_marcatipo`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_obtener_marcatipo`(
    IN e_bin VARCHAR(6),
    OUT s_codmar INT,
    OUT s_indtipt INT
)
BEGIN
    -- Declaración de variables (en líneas separadas)
    DECLARE v_mensaje TEXT;
    DECLARE v_mensaje_error TEXT;

    -- Handler de errores obligatorio
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica principal: 
    SELECT
        bn.bp_marca,
        bn.bp_tipo_tarjeta
    INTO
        s_codmar,
        s_indtipt
    FROM adq_tc_c_bin_propio AS bn
    WHERE bn.bp_s_num_bin = e_bin;

    -- Validar si se encontró el registro usando las variables de salida
    IF s_codmar IS NULL THEN
        -- Construir el mensaje de error usando SELECT INTO (para evitar SET, según estándar)
        SELECT CONCAT('No existe registro para el BIN proporcionado: ', e_bin) INTO v_mensaje_error;

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_mensaje_error;
    END IF;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_obtener_marcatipo` TO 'admin'@'%';