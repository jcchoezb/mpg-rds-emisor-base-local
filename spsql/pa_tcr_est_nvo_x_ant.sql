-- CALL pa_tcr_est_nvo_x_ant('0000000100',1);

CREATE PROCEDURE pa_tcr_est_nvo_x_ant(
    IN i_est_ant VARCHAR(10),
    IN i_tipo_producto TINYINT  -- 0=CUENTA, 1=TARJETA
)
BEGIN
    DECLARE v_estado_nuevo VARCHAR(4) DEFAULT NULL;
    DECLARE v_descripcion VARCHAR(255) DEFAULT NULL;
    DECLARE v_regla VARCHAR(100) DEFAULT NULL;
    DECLARE v_categoria_estado TINYINT DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT 'NOT_FOUND';
    DECLARE v_count_total INT DEFAULT 0;
    DECLARE v_count_tipo INT DEFAULT 0;

    -- Handler para errores SQL
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        SET v_status = 'ERROR';
    END;

    -- Validar parámetros de entrada
    IF i_est_ant IS NULL OR TRIM(i_est_ant) = '' THEN
        SELECT
            NULL as estado_nuevo,
            'Código de estado anterior requerido' as descripcion,
            'INVALID_INPUT_ESTADO' as regla,
            'INVALID_INPUT' as status,
            COALESCE(i_est_ant, 'NULL') as estado_anterior_consultado,
            COALESCE(i_tipo_producto, -1) as tipo_producto_solicitado;
    END IF;

    IF i_tipo_producto IS NULL OR i_tipo_producto NOT IN (0, 1) THEN
        SELECT
            NULL as estado_nuevo,
            'Tipo de producto debe ser 0 (CUENTA) o 1 (TARJETA)' as descripcion,
            'INVALID_INPUT_TIPO' as regla,
            'INVALID_INPUT' as status,
            LPAD(TRIM(i_est_ant), 10, '0') as estado_anterior_consultado,
            COALESCE(i_tipo_producto, -1) as tipo_producto_solicitado;
    END IF;

    -- Normalizar entrada (asegurar 10 dígitos con ceros a la izquierda)
    SET i_est_ant = LPAD(TRIM(i_est_ant), 10, '0');

    -- Contar mapeos totales y para el tipo específico
    SELECT COUNT(*)
    INTO v_count_total
    FROM emi_h_estado_ctatarj_bb
    WHERE eb_cod_estado_hist = i_est_ant
      AND eb_estado_registro = 0;

    SELECT COUNT(*)
    INTO v_count_tipo
    FROM emi_h_estado_ctatarj_bb
    WHERE eb_cod_estado_hist = i_est_ant
      AND eb_tipo_producto = i_tipo_producto
      AND eb_estado_registro = 0;

    -- Procesar según los mapeos encontrados
    IF v_count_total = 0 THEN
        -- No existe el código histórico
        SET v_estado_nuevo = 'N/A';
        SET v_descripcion = 'Código histórico no encontrado en tabla de homologación';
        SET v_regla = 'NO_MAPPING_FOUND';
        SET v_status = 'NOT_FOUND';

    ELSEIF v_count_tipo = 0 THEN
        -- Existe el código pero no para el tipo solicitado
        SET v_estado_nuevo = 'N/A';
        SET v_descripcion = CONCAT('Código histórico existe pero no está mapeado para ',
                                  CASE WHEN i_tipo_producto = 0 THEN 'CUENTA' ELSE 'TARJETA' END);
        SET v_regla = CONCAT('NO_MAPPING_FOR_',
                           CASE WHEN i_tipo_producto = 0 THEN 'CUENTA' ELSE 'TARJETA' END,
                           '_AVAILABLE_FOR_OTHER_TYPE');
        SET v_status = 'NOT_MAPPED_FOR_TYPE';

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
        FROM emi_h_estado_ctatarj_bb
        WHERE eb_cod_estado_hist = i_est_ant
          AND eb_tipo_producto = i_tipo_producto
          AND eb_estado_registro = 0
        LIMIT 1;

        SET v_regla = CONCAT('MAPEO_DIRECTO_',
                           CASE WHEN i_tipo_producto = 0 THEN 'CUENTA' ELSE 'TARJETA' END,
                           CASE WHEN v_count_total > 1 THEN '_MULTIPLE_AVAILABLE' ELSE '_UNIQUE' END);
        SET v_status = 'SUCCESS';
    END IF;

    -- Retornar resultados
    SELECT
        COALESCE(v_estado_nuevo, 'N/A') as estado_nuevo,
        COALESCE(v_descripcion, 'Estado no encontrado') as descripcion,
        COALESCE(v_regla, 'NO_RULE') as regla,
        v_status as status,
        i_est_ant as estado_anterior_consultado,
        CASE WHEN i_tipo_producto = 0 THEN 'CUENTA'
             WHEN i_tipo_producto = 1 THEN 'TARJETA'
             ELSE 'INVALID' END as tipo_producto_solicitado,
        -- Campos adicionales informativos
        v_count_total as mapeos_totales_disponibles,
        v_count_tipo as mapeos_para_tipo_solicitado,
        CASE WHEN v_categoria_estado = 0 THEN 'NORMAL'
             WHEN v_categoria_estado = 1 THEN 'CANCELACION'
             WHEN v_categoria_estado = 2 THEN 'BLOQUEO'
             ELSE NULL END as categoria_estado;

END;
