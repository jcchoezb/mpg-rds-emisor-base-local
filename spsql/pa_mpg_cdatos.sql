/****************************************************************************/
/*	Archivo:			pa_mpg_cdatos.sp                                    */
/*	Motor de Base:		MYSQL                                             	*/
/*	Base de datos:		DB_TC_ODS_EMI                                     	*/
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                               	*/
/*	Stored procedure:	pa_mpg_cdatos                                     	*/
/*	Procesamiento:		BATCH                                             	*/
/*	Ult.ControlTarea:	GPR-XXXX                                           	*/
/*	Disenado por:		Juan Carlos Choez                                 	*/
/*	Fecha de escritura:	22/Sep/2025                                      	*/
/*	Ult.Referencia:		REF 1                                             	*/
/****************************************************************************/
/*				IMPORTANTE                                             	 	*/
/*	"Este programa es parte de los paquetes bancarios propiedad de       	*/
/*	BANCO BOLIVARIANO S.A.                                               	*/
/*	Su uso no autorizado queda expresamente prohibido asi como           	*/
/*	cualquier alteracion o agregado hecho por alguno de sus              	*/
/*	usuarios sin el debido consentimiento por escrito de la              	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."      	*/
/****************************************************************************/
/*				PROPOSITO:                                              	*/
/*	Obtener los datos principales de la operación (emi_t_operacion_op)  	*/
/*	según la cuenta proporcionada, y devolverlos mediante parámetros     	*/
/*	de salida.                                                           	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                       	*/
/****************************************************************************/
/*  REF  FECHA        AUTOR                    RATIONAL                   	*/
/*  1    22/Sep/2025  Juan Carlos Choez      Creación inicial del SP  		*/
/*		Creaciòn inicial del sp												*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cdatos;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cdatos;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cdatos(
    IN e_opCuenta VARCHAR(10),
    OUT s_opId INT,
    OUT s_opCentalta VARCHAR(50),
    OUT s_opTipofac INT,
    OUT s_opLinref VARCHAR(50),
    OUT s_opTipolin VARCHAR(50),
    OUT s_opTipdocpag INT,
    OUT s_opRefdocpag VARCHAR(50)
)
BEGIN
    -- Handler para errores SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Handler para no encontrar resultados
    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        SET s_opId = NULL;
        SET s_opCentalta = NULL;
        SET s_opTipofac = NULL;
        SET s_opLinref = NULL;
        SET s_opTipolin = NULL;
        SET s_opTipdocpag = NULL;
        SET s_opRefdocpag = NULL;
    END;

    -- Selección de datos usando alias de tabla
    SELECT
        o.op_id,
        o.op_centalta,
        o.op_tipofac,
        o.op_linref,
        o.op_tipolin,
        o.op_tipdocpag,
        o.op_refdocpag
    INTO
        s_opId,
        s_opCentalta,
        s_opTipofac,
        s_opLinref,
        s_opTipolin,
        s_opTipdocpag,
        s_opRefdocpag
    FROM emi_t_operacion_op o
    WHERE o.op_cuenta = e_opCuenta
    LIMIT 1;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cdatos TO 'admin'@'%';
