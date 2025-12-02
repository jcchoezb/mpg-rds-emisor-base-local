CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mdp_consulta_gestiones`(
    IN p_ge_cuenta VARCHAR(12),
    IN p_ge_tarjeta VARCHAR(22),
    IN p_ge_tipogestion INT,
    IN p_fecha_desde VARCHAR(10),
    IN p_fecha_hasta VARCHAR(10),
    IN p_page INT,
    IN p_page_size INT
)
BEGIN
    DECLARE v_offset INT DEFAULT 0;
    DECLARE v_clave_generada VARCHAR(50);
    DECLARE v_total_registros INT DEFAULT 0;
    DECLARE v_cuenta_busqueda VARCHAR(12);
    DECLARE v_tarjeta_busqueda VARCHAR(22);

    -- Validar parámetros de entrada
    SET p_page = IFNULL(p_page, 1);
    SET p_page_size = IFNULL(p_page_size, 10);

    -- Calcular offset para paginación
    SET v_offset = (p_page - 1) * p_page_size;

    -- Limpiar y preparar variables de búsqueda
    SET v_cuenta_busqueda = TRIM(IFNULL(p_ge_cuenta, ''));
    SET v_tarjeta_busqueda = TRIM(IFNULL(p_ge_tarjeta, ''));

    -- Generar clave única si se proporciona tarjeta
    IF v_tarjeta_busqueda != '' THEN
        SET v_clave_generada = CONCAT(
            LEFT(v_tarjeta_busqueda, 6),
            RIGHT(CONCAT('000000000', IFNULL(v_cuenta_busqueda, '')), 7),
            RIGHT(CONCAT('000', RIGHT(LEFT(v_tarjeta_busqueda, 11), 3)), 3),
            RIGHT(v_tarjeta_busqueda, 4)
        );
    END IF;

    -- =====================================================
    -- PRIMER RESULTSET: DATOS DE LAS GESTIONES PAGINADAS
    -- =====================================================
    SELECT
        ge_id,
        DATE_FORMAT(ge_fenaci, '%Y-%m-%d') as ge_fenaci,
        ge_tipogestion,
        ge_descripcion,
        ge_ejecutivo,
        ge_tarjeta,
        ge_clave_unica,
        ge_cuenta,
        IFNULL(ge_monto, 0.0) as ge_monto
    FROM adq_t_gestiones_bb
    WHERE 1=1
        -- Filtro por cuenta (exacto o vacío/null)
        AND (
            v_cuenta_busqueda = ''
            OR TRIM(IFNULL(ge_cuenta, '')) = v_cuenta_busqueda
        )
        -- Filtro por tarjeta mejorado
        AND (
            v_tarjeta_busqueda = ''
            OR (
                v_clave_generada IS NOT NULL
                AND TRIM(IFNULL(ge_clave_unica, '')) = v_clave_generada
            )
            OR (
                -- Búsqueda alternativa por coincidencia parcial en tarjeta
                TRIM(IFNULL(ge_tarjeta, '')) LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%')
            )
        )
        -- Filtro por tipo de gestión
        AND (
            p_ge_tipogestion IS NULL
            OR ge_tipogestion = p_ge_tipogestion
        )
        -- Filtro por fecha desde
        AND (
            p_fecha_desde IS NULL
            OR p_fecha_desde = ''
            OR ge_fenaci >= STR_TO_DATE(p_fecha_desde, '%Y-%m-%d')
        )
        -- Filtro por fecha hasta
        AND (
            p_fecha_hasta IS NULL
            OR p_fecha_hasta = ''
            OR ge_fenaci <= STR_TO_DATE(p_fecha_hasta, '%Y-%m-%d')
        )
    ORDER BY ge_fenaci DESC, ge_id DESC
    LIMIT p_page_size OFFSET v_offset;

    -- =====================================================
    -- SEGUNDO RESULTSET: TOTAL DE REGISTROS PARA PAGINACIÓN
    -- =====================================================
    SELECT COUNT(*) as totalRegistros
    FROM adq_t_gestiones_bb
    WHERE 1=1
        -- Los mismos filtros que la consulta principal
        AND (
            v_cuenta_busqueda = ''
            OR TRIM(IFNULL(ge_cuenta, '')) = v_cuenta_busqueda
        )
        AND (
            v_tarjeta_busqueda = ''
            OR (
                v_clave_generada IS NOT NULL
                AND TRIM(IFNULL(ge_clave_unica, '')) = v_clave_generada
            )
            OR (
                TRIM(IFNULL(ge_tarjeta, '')) LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%')
            )
        )
        AND (
            p_ge_tipogestion IS NULL
            OR ge_tipogestion = p_ge_tipogestion
        )
        AND (
            p_fecha_desde IS NULL
            OR p_fecha_desde = ''
            OR ge_fenaci >= STR_TO_DATE(p_fecha_desde, '%Y-%m-%d')
        )
        AND (
            p_fecha_hasta IS NULL
            OR p_fecha_hasta = ''
            OR ge_fenaci <= STR_TO_DATE(p_fecha_hasta, '%Y-%m-%d')
        );

    -- =====================================================
    -- TERCER RESULTSET: INFORMACIÓN ADICIONAL DEL CLIENTE
    -- =====================================================

    SELECT
        IFNULL(mp_calpart, '') as mp_calpart,
        IFNULL(mp_nombenred, '') as mp_nombenred
    FROM emi_t_medio_pago_tarjeta mp  -- Ajusta el nombre de tu tabla
    WHERE 1=1
        AND (
            (v_cuenta_busqueda != '' AND TRIM(IFNULL(mp.mp_cuenta, '')) = v_cuenta_busqueda)
            OR
            (v_tarjeta_busqueda != '' AND (
                TRIM(IFNULL(mp.mp_pan, '')) = v_tarjeta_busqueda
            ))
        )
    LIMIT 1;

END