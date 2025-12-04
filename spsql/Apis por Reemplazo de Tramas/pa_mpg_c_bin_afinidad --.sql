
/****************************************************************************/
/*	Archivo:			pa_mpg_c_bin_afinidad.sp                            */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_bin_afinidad                               */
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
/*	PROPOSITO:	Consulta y valida la relación entre un BIN y una afinidad   */
/*  específica, devolviendo los códigos asociados de fidelización, concepto */
/*  económico y estampación.                                                */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025      Iroute (Stalin Consuegra)        GPR-6519          */
/* Creación inicial del SP                                                  */
/****************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_c_bin_afinidad;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_c_bin_afinidad;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_c_bin_afinidad(
	IN e_bin VARCHAR(8),
	IN e_afinidad_nombre VARCHAR(50),
	OUT s_cod_fidelizacion VARCHAR(3),
	OUT s_cod_concepto_econ VARCHAR(3),
	OUT s_cod_estampacion VARCHAR(2),
	OUT s_estado CHAR(1),
	OUT s_mensaje VARCHAR(100)
)
BEGIN
    -- ====================================================================
    -- 1. Declaración de VARIABLES y CONSTANTES (Debe ir PRIMERO)
    -- ====================================================================

    -- Constantes para estados
    DECLARE V_ESTADO_ACTIVO CHAR(1) DEFAULT 'A';
    DECLARE V_ESTADO_OK CHAR(1) DEFAULT 'O';
    DECLARE V_ESTADO_ERROR CHAR(1) DEFAULT 'E';
    DECLARE V_MENSAJE_EXITO VARCHAR(100) DEFAULT 'Éxito';
    DECLARE V_MENSAJE_NO_ENCONTRADO VARCHAR(100);

    -- Variables internas
    DECLARE v_af_id INT;
    DECLARE v_mensaje VARCHAR(255);

    -- ====================================================================
    -- 2. Declaración de HANDLERS (Debe ir DESPUÉS de todas las DECLAREs)
    -- ====================================================================

    -- Manejo de errores obligatorio (EXIT HANDLER)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        -- Asegurar que las salidas sean NULL y el estado sea 'E' en caso de error SQL
        SELECT NULL INTO s_cod_fidelizacion;
        SELECT NULL INTO s_cod_concepto_econ;
        SELECT NULL INTO s_cod_estampacion;
        SELECT V_ESTADO_ERROR INTO s_estado;
        SELECT 'Error SQL' INTO s_mensaje;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- ====================================================================
    -- 3. Lógica del Stored Procedure
    -- ====================================================================

    -- Inicializar la variable de mensaje para el caso de no encontrado
    SELECT CONCAT('No existe relación entre BIN ', e_bin, ' y afinidad ', e_afinidad_nombre)
    INTO V_MENSAJE_NO_ENCONTRADO;

    -- Intentar encontrar la relación BIN ↔ Afinidad
    SELECT
        a.af_id,
        a.af_cod_fidelizacion,
        a.af_cod_concepto_economico,
        a.af_cod_estampacion
    INTO
        v_af_id,
        s_cod_fidelizacion,
        s_cod_concepto_econ,
        s_cod_estampacion
    FROM
        adq_tc_c_bin_propio b
    INNER JOIN
        emi_t_bin_afinidad ba
        ON b.bp_id = ba.bp_id
    INNER JOIN
        emi_t_afinidad a
        ON ba.af_id = a.af_id
    WHERE
            b.bp_s_num_bin = e_bin
        AND a.af_nombre = e_afinidad_nombre
        AND b.bp_estado = V_ESTADO_ACTIVO
        AND a.af_estado = V_ESTADO_ACTIVO
    LIMIT 1;

    -- Si no se encontró relación (v_af_id es NULL)
    IF v_af_id IS NULL THEN
        SELECT V_ESTADO_ERROR INTO s_estado;
        SELECT V_MENSAJE_NO_ENCONTRADO INTO s_mensaje;
        -- Asignar NULL a las salidas (aunque ya deberían serlo por defecto de INTO)
        SELECT NULL INTO s_cod_fidelizacion;
        SELECT NULL INTO s_cod_concepto_econ;
        SELECT NULL INTO s_cod_estampacion;
    ELSE
        SELECT V_ESTADO_OK INTO s_estado;
        SELECT V_MENSAJE_EXITO INTO s_mensaje;
    END IF;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_c_bin_afinidad TO 'admin'@'%';