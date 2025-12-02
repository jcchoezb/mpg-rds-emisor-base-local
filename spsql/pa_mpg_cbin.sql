/****************************************************************************/
/*	Archivo:			pa_mpg_cbin.sp                                      */
/*	Motor de Base:		MYSQL                                           	*/
/*	Base de datos:		DB_TC_ODS_EMI                                   	*/
/*	Aplicacion:			Migración CREDIMATIC                              	*/
/*	Servidor: 			AWS                                              	*/
/*	Stored procedure:	pa_mpg_cbin                                     	*/
/*	Procesamiento:		BATCH                                           	*/
/*	Ult.ControlTarea:	GPR-XXXX                                         	*/
/*	Disenado por:		Iroute(Stalin Consuegra)                            */
/*	Fecha de escritura:	22/Sep/2025                                     	*/
/*	Ult.Referencia:		REF 1                                           	*/
/****************************************************************************/
/*				IMPORTANTE                                           	 	*/
/*	"Este programa es parte de los paquetes bancarios propiedad de     		*/
/*	BANCO BOLIVARIANO S.A.                                             		*/
/*	Su uso no autorizado queda expresamente prohibido asi como         		*/
/*	cualquier alteracion o agregado hecho por alguno de sus            		*/
/*	usuarios sin el debido consentimiento por escrito de la            		*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."    		*/
/****************************************************************************/
/*				PROPOSITO:                                            		*/
/*	Obtener la marca y tipo de tarjeta de un BIN propio,              		*/
/*	devolviendo los valores mediante parámetros de salida.             		*/
/****************************************************************************/
/*  MODIFICACIONES:                                                     	*/
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                   	*/
/*  1    22/Sep/2025  Juan Carlos Choez    Iroute(Stalin Consuegra)  		*/
/*		Creación inicial del SP 											*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cbin;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cbin;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cbin(
    IN e_bin VARCHAR(6),
    OUT s_codmar INT,
    OUT s_indtipt INT
)
BEGIN
    -- Manejo de errores SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Handler si no se encuentran filas
    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        SET s_codmar = NULL;
        SET s_indtipt = NULL;
    END;

    -- Consulta principal
    SELECT
        bn.bp_marca,
        bn.bp_tipo_tarjeta
    INTO
        s_codmar,
        s_indtipt
    FROM
        adq_tc_c_bin_propio bn
    WHERE
        bn.bp_s_num_bin = e_bin
    LIMIT 1;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cbin TO 'admin'@'%';
