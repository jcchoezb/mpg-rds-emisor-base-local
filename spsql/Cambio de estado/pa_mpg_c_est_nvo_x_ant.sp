
  /****************************************************************************/
/*	Archivo:			pa_mpg_c_est_nvo_x_ant.sp                             */
/*	Motor de Base:		MYSQL                                                 */
/*	Base de datos:		db_tc_ods_emi                                         */
/*	Aplicacion:			Migración CREDIMATIC                                  */
/*	Servidor: 			AWS                                                   */
/*	Stored procedure:	pa_mpg_c_est_nvo_x_ant                                */
/*	Procesamiento:		BATCH                                                 */
/*	Ult.ControlTarea:	GPR-6531                                              */
/*	Disenado por:		Iroute (Angel Zambrano)                               */
/*	Fecha de escritura:	25/Ago/2025                                           */
/*	Ult.Referencia:		REF 1                                                 */
/******************************************************************************/
/*						IMPORTANTE                                            */
/*	"Este programa es parte de los paquetes bancarios propiedad de            */
/*	BANCO BOLIVARIANO S.A.                                                    */
/*	Su uso no autorizado queda expresamente prohibido asi como                */
/*	cualquier alteracion o agregado hecho por alguno de sus                   */
/*	usuarios sin el debido consentimiento por escrito de la                   */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."           */
/******************************************************************************/
/*	PROPOSITO:	Obtiene el código de estado BB (nuevo) a partir de un código  */
/*  de estado histórico (anterior) y el tipo de producto.                     */
/******************************************************************************/
/* MODIFICACIONES:                                                            */
/******************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                  */
/* 1    25/Ago/2025      Iroute (Angel Zambrano)        GPR-6531              */
/* Creación inicial del SP                                                    */
/******************************************************************************/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS pa_mpg_c_est_nvo_x_ant;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_c_est_nvo_x_ant;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_c_est_nvo_x_ant(
    IN e_est_ant VARCHAR(10),
    IN e_tipo_producto TINYINT -- 0=CUENTA, 1=TARJETA
)
BEGIN
    -- ====================================================================
    -- 1. Declaración de VARIABLES y CONSTANTES (Debe ir PRIMERO)
    -- ====================================================================

    -- Constantes obligatorias
    DECLARE V_TIPO_CUENTA             TINYINT DEFAULT 0;
    DECLARE V_TIPO_TARJETA            TINYINT DEFAULT 1;
    DECLARE V_ESTADO_REG_ACTIVO       TINYINT DEFAULT 0; -- Asumiendo 0 es ACTIVO por el SP original
    DECLARE V_COD_ESTADO_NO_APLICA    VARCHAR(4) DEFAULT 'N/A';

    -- Variables obligatorias con prefijo 'v_'
    DECLARE v_estado_nuevo      VARCHAR(4)   DEFAULT NULL;
    DECLARE v_descripcion       VARCHAR(255) DEFAULT NULL;
    DECLARE v_regla             VARCHAR(100) DEFAULT NULL;
    DECLARE v_categoria_estado  TINYINT      DEFAULT NULL;
    DECLARE v_status            VARCHAR(20)  DEFAULT 'NOT_FOUND';
    DECLARE v_count_total       INT          DEFAULT 0;
    DECLARE v_count_tipo        INT          DEFAULT 0;
    DECLARE v_est_ant_normalizado VARCHAR(10) DEFAULT NULL;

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

    -- Paso 1: Validar parámetros de entrada (Asignación a variables de salida, NO SELECT temprano)
    IF e_est_ant IS NULL OR TRIM(e_est_ant) = '' THEN
        SELECT 'INVALID_INPUT' INTO v_status;
        SELECT 'Código de estado anterior requerido' INTO v_descripcion;
        SELECT 'INVALID_INPUT_ESTADO' INTO v_regla;
    ELSEIF e_tipo_producto IS NULL OR e_tipo_producto NOT IN (V_TIPO_CUENTA, V_TIPO_TARJETA) THEN
        SELECT 'INVALID_INPUT' INTO v_status;
        SELECT 'Tipo de producto debe ser 0 (CUENTA) o 1 (TARJETA)' INTO v_descripcion;
        SELECT 'INVALID_INPUT_TIPO' INTO v_regla;
    END IF;

    -- Si la validación falló, salimos de la lógica y vamos al SELECT final
    IF v_status = 'INVALID_INPUT' THEN
        SELECT COALESCE(e_est_ant, 'NULL') INTO v_est_ant_normalizado;
    ELSE
        -- Normalizar entrada (asegurar 10 dígitos con ceros a la izquierda)
        SELECT LPAD(TRIM(e_est_ant), 10, '0') INTO v_est_ant_normalizado;

        -- Paso 2: Contar mapeos totales y para el tipo específico
        SELECT
            COUNT(CASE WHEN eb_estado_registro = V_ESTADO_REG_ACTIVO THEN 1 ELSE NULL END),
            COUNT(CASE WHEN eb_tipo_producto = e_tipo_producto AND eb_estado_registro = V_ESTADO_REG_ACTIVO THEN 1 ELSE NULL END)
        INTO
            v_count_total,
            v_count_tipo
        FROM
            emi_h_estado_ctatarj_bb
        WHERE
            eb_cod_estado_hist = v_est_ant_normalizado;

        -- Paso 3: Procesar según los mapeos encontrados
        IF v_count_total = 0 THEN
            -- No existe el código histórico
            SELECT V_COD_ESTADO_NO_APLICA INTO v_estado_nuevo;
            SELECT 'Código histórico no encontrado en tabla de homologación' INTO v_descripcion;
            SELECT 'NO_MAPPING_FOUND' INTO v_regla;
            SELECT 'NOT_FOUND' INTO v_status;

        ELSEIF v_count_tipo = 0 THEN
            -- Existe el código pero no para el tipo solicitado
            SELECT V_COD_ESTADO_NO_APLICA INTO v_estado_nuevo;
            SELECT CONCAT('Código histórico existe pero no está mapeado para ',
                         CASE WHEN e_tipo_producto = V_TIPO_CUENTA THEN 'CUENTA' ELSE 'TARJETA' END)
            INTO v_descripcion;
            SELECT CONCAT('NO_MAPPING_FOR_',
                          CASE WHEN e_tipo_producto = V_TIPO_CUENTA THEN 'CUENTA' ELSE 'TARJETA' END,
                          '_AVAILABLE_FOR_OTHER_TYPE')
            INTO v_regla;
            SELECT 'NOT_MAPPED_FOR_TYPE' INTO v_status;

        ELSE
            -- Existe mapeo para el tipo solicitado
            SELECT
                eb_cod_estado_bb,
                eb_descripcion_estado,
                eb_estado
            INTO
                v_estado_nuevo,
                v_descripcion,
                v_categoria_estado
            FROM
                emi_h_estado_ctatarj_bb
            WHERE
                    eb_cod_estado_hist = v_est_ant_normalizado
                AND eb_tipo_producto = e_tipo_producto
                AND eb_estado_registro = V_ESTADO_REG_ACTIVO
            LIMIT 1;

            SELECT CONCAT('MAPEO_DIRECTO_',
                          CASE WHEN e_tipo_producto = V_TIPO_CUENTA THEN 'CUENTA' ELSE 'TARJETA' END,
                          CASE WHEN v_count_total > 1 THEN '_MULTIPLE_AVAILABLE' ELSE '_UNIQUE' END)
            INTO v_regla;
            SELECT 'SUCCESS' INTO v_status;
        END IF;
    END IF;

    -- Paso 4: Retornar resultados (único SELECT de salida)
    SELECT
        COALESCE(v_estado_nuevo, V_COD_ESTADO_NO_APLICA) AS estado_nuevo,
        COALESCE(v_descripcion, 'Error no especificado') AS descripcion,
        COALESCE(v_regla, 'NO_RULE') AS regla,
        v_status AS status,
        v_est_ant_normalizado AS estado_anterior_consultado,
        CASE WHEN e_tipo_producto = V_TIPO_CUENTA THEN 'CUENTA'
             WHEN e_tipo_producto = V_TIPO_TARJETA THEN 'TARJETA'
             ELSE 'INVALID' END AS tipo_producto_solicitado,
        -- Campos adicionales informativos
        v_count_total AS mapeos_totales_disponibles,
        v_count_tipo AS mapeos_para_tipo_solicitado,
        CASE WHEN v_categoria_estado = 0 THEN 'NORMAL'
             WHEN v_categoria_estado = 1 THEN 'CANCELACION'
             WHEN v_categoria_estado = 2 THEN 'BLOQUEO'
             ELSE NULL END AS categoria_estado;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_c_est_nvo_x_ant TO 'admin'@'%';