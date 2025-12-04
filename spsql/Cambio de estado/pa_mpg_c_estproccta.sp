
/****************************************************************************/
/*	Archivo:			pa_mpg_c_estproccta.sp                              */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_estproccta                                 */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6531                                            */
/*	Disenado por:		Iroute (Angel Zambrano)                             */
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
/*	PROPOSITO:	Obtiene el último estado de una cuenta y lo mapea a los     */
/*  códigos de procesadora.                                                 */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025      Iroute (Angel Zambrano)       GPR-6531             */
/* Creación inicial del SP                                                  */
/****************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_c_estproccta;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_c_estproccta;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_c_estproccta(
    IN e_cta VARCHAR(20)
)
BEGIN
    -- ====================================================================
    -- 1. Declaración de VARIABLES y CONSTANTES (Debe ir PRIMERO)
    -- ====================================================================

    -- Constantes obligatorias
    DECLARE V_TIPO_ENTIDAD_CUENTA INT DEFAULT 0;
    DECLARE V_TIPO_ULTIMO_ESTADO  INT DEFAULT 1;
    DECLARE V_ESTADO_REG_ACTIVO   INT DEFAULT 1;
    DECLARE V_ESTADO_REG_INACTIVO INT DEFAULT 0;
    DECLARE V_TIPO_PRODUCTO_CUENTA INT DEFAULT 0;

    -- Variables obligatorias con prefijo 'v_'
    DECLARE v_estado_id         INT          DEFAULT NULL;
    DECLARE v_fecha_cambio      DATETIME     DEFAULT NULL;
    DECLARE v_cod_procesadora   VARCHAR(50)  DEFAULT NULL;
    DECLARE v_descripcion       VARCHAR(255) DEFAULT NULL;
    DECLARE v_fecha_proc        DATETIME     DEFAULT NULL;

    DECLARE v_cod_bloq          VARCHAR(10)  DEFAULT NULL;
    DECLARE v_indsitcta         VARCHAR(10)  DEFAULT NULL;
    DECLARE v_codestcta         VARCHAR(10)  DEFAULT NULL;

    DECLARE v_status            VARCHAR(20)  DEFAULT 'NOT_FOUND';
    DECLARE v_cuenta_consultada VARCHAR(20)  DEFAULT NULL;
    DECLARE v_msj_error_salida  VARCHAR(255) DEFAULT NULL;

    -- Variable para manejo de error
    DECLARE v_mensaje           VARCHAR(255);

    -- ====================================================================
    -- 2. Declaración de HANDLERS (Debe ir DESPUÉS de todas las DECLAREs)
    -- ====================================================================

    -- Manejo de errores obligatorio (EXIT HANDLER)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- ====================================================================
    -- 3. Lógica del Stored Procedure
    -- ====================================================================

    -- Validación de entrada (Asignación a variables de salida)
    IF e_cta IS NULL OR TRIM(e_cta) = '' THEN
        SELECT 'INVALID_INPUT' INTO v_status;
        SELECT 'Número de cuenta requerido' INTO v_msj_error_salida;
        SELECT COALESCE(e_cta, 'NULL') INTO v_cuenta_consultada;
    ELSE
        SELECT TRIM(e_cta) INTO v_cuenta_consultada;

        -- Último estado de la cuenta
        SELECT
            h.he_est_act,
            h.he_fec_camb
        INTO
            v_estado_id,
            v_fecha_cambio
        FROM
            emi_t_hist_esta_cta_tarj h
        WHERE
                h.he_cta_tarj = v_cuenta_consultada
            AND h.he_tip_ent  = V_TIPO_ENTIDAD_CUENTA
            AND h.he_ult_est  = V_TIPO_ULTIMO_ESTADO
            AND h.he_est_reg  = V_ESTADO_REG_ACTIVO
        ORDER BY
            h.he_fec_camb DESC,
            h.he_id_tx DESC
        LIMIT 1;

        IF v_estado_id IS NOT NULL THEN
            -- Mapeo a códigos de procesadora
            SELECT
                ep.ep_cod_procesadora,
                ep.ep_desc_estado,
                ep.ep_creado_en
            INTO
                v_cod_procesadora,
                v_descripcion,
                v_fecha_proc
            FROM
                emi_h_estado_procesadora ep
            WHERE
                    ep.ep_cod_estado_bb   = v_estado_id
                AND ep.tipo_producto      = V_TIPO_PRODUCTO_CUENTA
                AND ep.ep_estado_registro = V_ESTADO_REG_INACTIVO
            LIMIT 1;

            IF v_cod_procesadora IS NOT NULL THEN
                -- Descomposición de la cadena de procesadora (reemplazando SET por SELECT INTO)
                SELECT TRIM(v_cod_procesadora) INTO v_cod_procesadora;

                IF v_cod_procesadora LIKE '%-%-%' THEN
                    SELECT SUBSTRING_INDEX(v_cod_procesadora, '-', 1)                             INTO v_cod_bloq;
                    SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(v_cod_procesadora, '-', 2), '-', -1) INTO v_indsitcta;
                    SELECT SUBSTRING_INDEX(v_cod_procesadora, '-', -1)                             INTO v_codestcta;
                ELSEIF v_cod_procesadora LIKE '%-%' THEN
                    SELECT SUBSTRING_INDEX(v_cod_procesadora, '-', 1) INTO v_cod_bloq;
                    SELECT SUBSTRING_INDEX(v_cod_procesadora, '-', -1) INTO v_indsitcta;
                    SELECT '0' INTO v_codestcta;
                ELSE
                    SELECT v_cod_procesadora INTO v_cod_bloq;
                    SELECT '0' INTO v_indsitcta;
                    SELECT '0' INTO v_codestcta;
                END IF;

                SELECT 'SUCCESS' INTO v_status;
            ELSE
                -- Hay estado BB pero no mapeo en tabla de procesadora
                SELECT 'NOT_MAPPED' INTO v_status;
                SELECT 'Estado encontrado en BB, sin mapeo a procesadora' INTO v_msj_error_salida;
            END IF;
        ELSE
            -- No hay historial para la cuenta
            SELECT 'Sin estado actual para la cuenta' INTO v_msj_error_salida;
            SELECT 'NOT_FOUND' INTO v_status;
        END IF;
    END IF;

    -- Respuesta única y consistente
    SELECT
        COALESCE(v_cod_bloq, 'N/A')                                      AS cod_bloq,
        COALESCE(v_indsitcta, 'N/A')                                     AS indsitcta,
        COALESCE(v_codestcta, 'N/A')                                     AS codestcta,
        COALESCE(v_descripcion, v_msj_error_salida, 'N/A')               AS descripcion,
        COALESCE(v_fecha_proc, v_fecha_cambio, NULL)                     AS fecha,
        v_status                                                         AS status,
        v_cuenta_consultada                                              AS cuenta_consultada;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_c_estproccta TO 'admin'@'%';