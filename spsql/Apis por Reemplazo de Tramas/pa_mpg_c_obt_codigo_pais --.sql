/****************************************************************************/
/*	Archivo:			pa_mpg_c_obt_codigo_pais.sp                         */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_obt_codigo_pais                            */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6519                                            */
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
/*	PROPOSITO:	Obtener el código numérico de país a partir del código      */
/*  alpha-3 (ISO 3166).                                                     */ 
/****************************************************************************/
/*	MODIFICACIONES:                                                         */
/****************************************************************************/
/*	REF	FECHA		AUTOR		RATIONAL                                    */
/*	1	25/Ago/2025	Iroute (Stalin Consuegra)	GPR-6519                    */
/*	 	Creación inicial del SP corregido según estándares                  */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_obt_codigo_pais`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_obt_codigo_pais`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_obt_codigo_pais`(
    IN  e_codigo_alpha3 CHAR(3),
    OUT s_codigo_numerico INT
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

    -- Lógica principal: Obtener el código numérico
    SELECT
        codigo_numerico
    INTO
        s_codigo_numerico
    FROM
        emi_paises_iso3166
    WHERE
        codigo_alpha3 = e_codigo_alpha3
    LIMIT 1;

    -- Validar si se encontró el registro
    IF s_codigo_numerico IS NULL THEN
        -- Construir el mensaje de error usando SELECT INTO (para evitar SET, según estándar)
        SELECT CONCAT('No existe código numérico para el alpha-3: ', e_codigo_alpha3) INTO v_mensaje_error;

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_mensaje_error;
    END IF;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_obt_codigo_pais` TO 'admin'@'%';