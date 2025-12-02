-- CALL pa_tcr_est_proc_cta('887766554433');

CREATE PROCEDURE pa_tcr_est_proc_cta(
    IN i_cta VARCHAR(20)
)
BEGIN
    DECLARE v_estado_id INT DEFAULT NULL;
    DECLARE v_fecha_cambio DATETIME DEFAULT NULL;
    DECLARE v_cod_procesadora VARCHAR(10) DEFAULT NULL;
    DECLARE v_descripcion VARCHAR(255) DEFAULT NULL;
    DECLARE v_fecha_proc DATETIME DEFAULT NULL;


    DECLARE v_cod_bloq VARCHAR(3) DEFAULT NULL;
    DECLARE v_indsitcta VARCHAR(3) DEFAULT NULL;
    DECLARE v_codestcta VARCHAR(3) DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT 'NOT_FOUND';

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        SET v_status = 'ERROR';
    END;

    IF i_cta IS NULL OR TRIM(i_cta) = '' THEN
        SELECT
            NULL as cod_bloq,
            NULL as indsitcta,
            NULL as codestcta,
            'Número de cuenta requerido' as descripcion,
            NULL as fecha,
            'INVALID_INPUT' as status,
            COALESCE(i_cta, 'NULL') as cuenta_consultada;
    END IF;

    SELECT
        h.he_est_act,
        h.he_fec_camb
    INTO
        v_estado_id,
        v_fecha_cambio
    FROM emi_t_hist_esta_cta_tarj h
    WHERE h.he_cta_tarj = TRIM(i_cta)
      AND h.he_tip_ent = 0  -- 0 para cuentas
      AND h.he_ult_est = 1  -- Estado actual
      AND h.he_est_reg = 1  -- Registro activo
    ORDER BY h.he_fec_camb DESC, h.he_id_tx DESC
    LIMIT 1;

    IF v_estado_id IS NOT NULL THEN
        SELECT
            ep.ep_cod_procesadora,
            ep.ep_desc_estado,
            ep.ep_creado_en
        INTO
            v_cod_procesadora,
            v_descripcion,
            v_fecha_proc
        FROM emi_h_estado_procesadora ep
        WHERE ep.ep_cod_estado_bb = v_estado_id
          AND ep.tipo_producto = 0  -- Cuentas
          AND ep.ep_estado_registro = 0;  -- Registro activo

        IF v_cod_procesadora IS NOT NULL THEN

            IF v_cod_procesadora LIKE '%-%-%' THEN
                -- Formato: codigobloqueo-indsitcta-codestcta
                SET v_cod_bloq = SUBSTRING_INDEX(v_cod_procesadora, '-', 1);
                SET v_indsitcta = SUBSTRING_INDEX(SUBSTRING_INDEX(v_cod_procesadora, '-', 2), '-', -1);
                SET v_codestcta = SUBSTRING_INDEX(v_cod_procesadora, '-', -1);
            ELSEIF v_cod_procesadora LIKE '%-%' THEN
                -- Formato: codigobloqueo-indsitcta (sin codestcta)
                SET v_cod_bloq = SUBSTRING_INDEX(v_cod_procesadora, '-', 1);
                SET v_indsitcta = SUBSTRING_INDEX(v_cod_procesadora, '-', -1);
                SET v_codestcta = '0';  -- Valor por defecto
            ELSE
                -- Formato simple: solo un código
                SET v_cod_bloq = v_cod_procesadora;
                SET v_indsitcta = '0';  -- Valor por defecto
                SET v_codestcta = '0';  -- Valor por defecto
            END IF;

            SET v_status = 'SUCCESS';
        ELSE
            SET v_status = 'NOT_MAPPED';  -- Existe estado pero no está mapeado en procesadora
        END IF;
    END IF;

    -- Retornar resultados
    SELECT
        COALESCE(v_cod_bloq, 'N/A') as cod_bloq,
        COALESCE(v_indsitcta, 'N/A') as indsitcta,
        COALESCE(v_codestcta, 'N/A') as codestcta,
        COALESCE(v_descripcion, 'Estado no encontrado en procesadora') as descripcion,
        COALESCE(v_fecha_proc, v_fecha_cambio) as fecha,
        v_status as status,
        TRIM(i_cta) as cuenta_consultada;

END;