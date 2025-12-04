/****************************************************************************/
/*	Archivo:			pa_mpg_c_esttarjcta.sp                              */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_esttarjcta                                 */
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
/*	PROPOSITO:	Consulta y devuelve el listado de tarjetas activas          */
/*  asociadas a una cuenta, incluyendo sus estados actuales en el Banco y   */
/*  la Procesadora, y aplica enmascaramiento al PAN.                        */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025      Iroute (Angel Zambrano)        GPR-6531            */
/* Creación inicial del SP corregido según estándares                       */
/****************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_c_esttarjcta;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_c_esttarjcta;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_c_esttarjcta(
    IN e_cta VARCHAR(20)
)
BEGIN
    -- ====================================================================
    -- 1. Declaración de VARIABLES y CONSTANTES (Debe ir PRIMERO)
    -- ====================================================================

    -- Constantes para el SP
    DECLARE V_TIPO_ENT_TARJETA  TINYINT     DEFAULT 1;
    DECLARE V_ULTIMO_ESTADO     TINYINT     DEFAULT 1;
    DECLARE V_ESTADO_REG_ACTIVO TINYINT     DEFAULT 1;
    DECLARE V_ESTADO_REG_INACTIVO_BB TINYINT DEFAULT 0;
    DECLARE V_FECHA_BAJA_ACTIVA DATE        DEFAULT '1900-01-01';

    -- Variables para parámetros de enmascaramiento (valores por defecto iniciales)
    DECLARE v_char_mask         VARCHAR(1)  DEFAULT 'X';
    DECLARE v_num_mask          INT         DEFAULT 6;
    DECLARE v_num_bin           INT         DEFAULT 8;

    -- Variables de control y estatus de salida
    DECLARE v_status            VARCHAR(20) DEFAULT 'SUCCESS';
    DECLARE v_mensaje           VARCHAR(255) DEFAULT NULL;
    DECLARE v_cta_consultada    VARCHAR(20) DEFAULT NULL;

    -- Variable para manejo de error
    DECLARE v_sql_mensaje       VARCHAR(255);

    -- ====================================================================
    -- 2. Declaración de HANDLERS (Debe ir DESPUÉS de todas las DECLAREs)
    -- ====================================================================

    -- Manejo de errores obligatorio (EXIT HANDLER)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_sql_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_sql_mensaje;
    END;

    -- ====================================================================
    -- 3. Lógica del Stored Procedure
    -- ====================================================================

    -- Validar parámetro de entrada
    IF e_cta IS NULL OR TRIM(e_cta) = '' THEN
        SELECT 'ENTRADA_INVALIDA' INTO v_status;
        SELECT 'Número de cuenta requerido' INTO v_mensaje;
        SELECT COALESCE(e_cta, 'NULL') INTO v_cta_consultada;
    ELSE
        SELECT TRIM(e_cta) INTO v_cta_consultada;

        -- Obtener parámetros de enmascaramiento usando SELECT INTO
        SELECT pa_valor
        INTO v_char_mask
        FROM adq_tc_m_parametros
        WHERE pa_nombre = 'CHARMASK'
        LIMIT 1;

        SELECT CAST(pa_valor AS UNSIGNED)
        INTO v_num_mask
        FROM adq_tc_m_parametros
        WHERE pa_nombre = 'NUMMASK'
        LIMIT 1;

        SELECT CAST(pa_valor AS UNSIGNED)
        INTO v_num_bin
        FROM adq_tc_m_parametros
        WHERE pa_nombre = 'NUMBIN'
        LIMIT 1;

        -- Consulta principal: obtener tarjetas asociadas a la cuenta con sus estados
        SELECT
            -- Información de la tarjeta enmascarada
            fn_enmascarar(1, v_char_mask, v_num_bin, v_num_mask, mp.mp_pan) AS tarjeta_ofuscada,

            -- Estados actuales de la procesadora
            mp.mp_codblq AS codigo_bloqueo,
            mp.mp_indsittar AS indsittar,

            -- Estado actual del banco (desde historial)
            bb_actual.eb_cod_estado_bb AS estado_actual_banco,
            bb_actual.eb_cod_estado_hist AS estado_anterior_10dig,
            bb_actual.eb_descripcion_estado AS descripcion_estado,

            -- Información de procesadora (si existe mapeo)
            ep.ep_cod_procesadora AS estado_procesadora,

            -- Fechas
            hist.he_fec_camb AS fecha_cambio_estado,
            mp.mp_fecultblq AS fecha_ultimo_bloqueo,

            -- Información adicional
            mp.mp_cuenta AS cuenta_asociada,
            hist.he_ult_est AS es_estado_actual,

            -- Status de la consulta
            v_status AS query_status

        FROM
            emi_t_medio_pago_tarjeta mp

        -- Join con historial de estados (buscar estado actual)
        INNER JOIN
            emi_t_hist_esta_cta_tarj hist
            ON hist.he_tarj = mp.mp_pan
            AND hist.he_tip_ent = V_TIPO_ENT_TARJETA
            AND hist.he_ult_est = V_ULTIMO_ESTADO
            AND hist.he_est_reg = V_ESTADO_REG_ACTIVO

        -- Join con tabla de estados del banco
        LEFT JOIN
            emi_h_estado_ctatarj_bb bb_actual
            ON bb_actual.eb_id_estado = hist.he_est_act
            AND bb_actual.eb_tipo_producto = V_TIPO_ENT_TARJETA
            AND bb_actual.eb_estado_registro = V_ESTADO_REG_INACTIVO_BB

        -- Join con estados de procesadora (si existe mapeo)
        LEFT JOIN
            emi_h_estado_procesadora ep
            ON ep.ep_cod_estado_bb = hist.he_est_act
            AND ep.tipo_producto = V_TIPO_ENT_TARJETA
            AND ep.ep_estado_registro = V_ESTADO_REG_INACTIVO_BB

        WHERE
            mp.mp_cuenta = v_cta_consultada
            AND mp.mp_fecbaja = V_FECHA_BAJA_ACTIVA -- Tarjetas activas

        ORDER BY
            mp.mp_fecalta DESC, -- Más recientes primero
            mp.mp_pan;
    END IF;

    -- Si hubo un error de validación inicial, se devuelve esta estructura (único SELECT)
    IF v_status = 'ENTRADA_INVALIDA' THEN
        SELECT
            NULL AS tarjeta_ofuscada,
            NULL AS codigo_bloqueo,
            NULL AS indsittar,
            NULL AS estado_actual_banco,
            NULL AS estado_anterior_10dig,
            v_mensaje AS descripcion_estado,
            NULL AS estado_procesadora,
            NULL AS fecha_cambio_estado,
            NULL AS fecha_ultimo_bloqueo,
            v_cta_consultada AS cuenta_asociada,
            NULL AS es_estado_actual,
            v_status AS query_status;
    END IF;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_c_esttarjcta TO 'admin'@'%';