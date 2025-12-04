

/****************************************************************************/
/*	Archivo:			pa_mpg_cconsultipotarj.sp                           */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_cconsultipotarj                              */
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
/*	PROPOSITO:	Consulta la descripción del tipo de BIN (identificador de   */
/*  tarjeta) a partir de los primeros dígitos de una tarjeta.               */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025      Iroute (Stalin Consuegra)        GPR-6520          */
/* Creación inicial del SP                                                  */
/****************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_cconsultipotarj;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cconsultipotarj;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cconsultipotarj(
	IN e_numerotarjeta VARCHAR(20),
    OUT s_tipobin VARCHAR(30)
)
BEGIN
    -- ====================================================================
    -- 1. Declaración de VARIABLES y CONSTANTES
    -- ====================================================================

    DECLARE v_bin VARCHAR(8);
    DECLARE v_mensaje VARCHAR(255);

    -- ====================================================================
    -- 2. Declaración de HANDLERS
    -- ====================================================================

    -- Manejo de errores obligatorio (EXIT HANDLER)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SELECT NULL INTO s_tipobin; -- Asegura que la salida sea NULL en caso de error
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- ====================================================================
    -- 3. Lógica del Stored Procedure
    -- ====================================================================

    -- Obtener el BIN (los primeros 6 dígitos), reemplazando SET por SELECT INTO
    SELECT LEFT(e_numerotarjeta, 6) INTO v_bin;

    -- Consulta y asignación del resultado a la variable de salida
	SELECT
        bp_descripcion
	INTO
        s_tipobin
	FROM
        adq_tc_c_bin_propio
	WHERE
        bp_s_num_bin COLLATE utf8mb4_general_ci = v_bin COLLATE utf8mb4_general_ci;

    -- Si la consulta no encuentra resultados, s_tipobin seguirá siendo NULL
    -- Se podría agregar un manejo de caso no encontrado si fuera necesario,
    -- pero para consultas directas se asume que NULL indica 'No encontrado'.

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cconsultipotarj TO 'admin'@'%';
