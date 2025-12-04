
/*****************************************************************************/
/*	Archivo:			pa_mpg_gtarjetaseg.sp                                */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                 */
/*	Servidor: 			AWS                                                  */
/*	Stored procedure:	pa_mpg_gtarjetaseg                                   */
/*	Procesamiento:		BATCH                                                */
/*	Ult.ControlTarea:	GPR-6530                                             */
/*	Disenado por:		Iroute (Juan Choez)                                  */
/*	Fecha de escritura:	25/Ago/2025                                          */
/*	Ult.Referencia:		REF 1                                                */
/*****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/*****************************************************************************/
/*	PROPOSITO:	Consulta general de transacciones de seguro por número de    */
/* tarjeta (PAN) en tablas de Incoming (3) u Outgoing (4) con paginación.    */
/*****************************************************************************/
/*	MODIFICACIONES:                                                          */
/*****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Juan Choez)        GPR-6530                     */
/*	     Creación inicial del SP                                             */
/*****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_gtarjetaseg;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_gtarjetaseg;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_gtarjetaseg( -- Nomenclatura: pa_mpg_gtarjetaseg (General, Tarjeta, Seguro)
    -- Parámetros de entrada (Prefijo e_)
    IN e_tipo_transaccion VARCHAR(8),
    IN e_marca INT,
    IN e_tipo_transaccion_val INT,
    IN e_numero_tarjeta VARCHAR(19),
    IN e_fecha_desde DATE,
    IN e_fecha_hasta DATE,
    IN e_limite INT,      -- Número de registros por página; si = 0 devuelve todos
    IN e_offset INT       -- Desplazamiento para la página actual
)
BEGIN
    -- Declaración de variables (Prefijo v_)
    DECLARE v_total_registros INT;
    DECLARE v_total_paginas INT;
    DECLARE v_limite INT;
    DECLARE v_offset INT;
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica del SP

    -- Inicialización de variables locales para manipulación de paginación (Estándar 4: No usar SET)
    SELECT e_limite INTO v_limite;
    SELECT e_offset INTO v_offset;

    -- Validar límites y offsets (Reemplazo de SET con SELECT INTO)
    IF v_limite <= 0 THEN -- Se cambió la validación de '< 0' a '<= 0' para usar el valor por defecto si el límite es 0, a menos que el 0 esté manejado explícitamente más abajo.
        -- Valor por defecto si limite es <= 0
        SELECT 15 INTO v_limite;
    END IF;

    IF v_offset < 0 THEN
        SELECT 0 INTO v_offset;
    END IF;

    -- ===============================
    -- CONSULTA PARA TIPO TRANSACCIÓN = '3' (Incoming)
    -- ===============================
    IF e_tipo_transaccion = '3' THEN

        -- Calcular total de registros según filtros
        SELECT
            COUNT(*)
        INTO
            v_total_registros
        FROM
            emi_t_incoming
        WHERE
            in_r1_cod_mar = e_marca
            AND in_r1_tipo_tran = e_tipo_transaccion_val
            AND in_r1_fec_oper BETWEEN e_fecha_desde AND e_fecha_hasta
            AND in_r1_pan = e_numero_tarjeta;

        -- Manejo de “mostrar todos” si el límite inicial (e_limite) fue 0
        IF e_limite = 0 THEN
            SELECT 1 INTO v_total_paginas;
            SELECT v_total_registros INTO v_limite; -- Se usa el total de registros como límite
            SELECT 0 INTO v_offset;
        ELSE
            -- Calcular total de páginas
            SELECT CEIL(v_total_registros / v_limite) INTO v_total_paginas;
        END IF;

        -- Devolver totales al frontend
        SELECT v_total_registros AS total, v_total_paginas AS paginas;

        -- Devolver registros de la página actual (Estándar 4: Sin SELECT *)
        SELECT
            in_r1_cod_mar,          -- Código de Marca
            in_r1_tipo_tran,        -- Tipo de Transacción
            in_r1_pan,              -- Número de Tarjeta (PAN)
            in_r1_fec_oper,         -- Fecha de Operación
            in_monto,               -- Monto de la Transacción (Placeholder: Columna real)
            in_otra_columna         -- Otra Columna Requerida (Placeholder: Columna real)
        FROM
            emi_t_incoming
        WHERE
            in_r1_cod_mar = e_marca
            AND in_r1_tipo_tran = e_tipo_transaccion_val
            AND in_r1_fec_oper BETWEEN e_fecha_desde AND e_fecha_hasta
            AND in_r1_pan = e_numero_tarjeta
        ORDER BY
            in_r1_fec_oper DESC
        LIMIT v_limite OFFSET v_offset;

    -- ===============================
    -- CONSULTA PARA TIPO TRANSACCIÓN = '4' (Outgoing)
    -- ===============================
    ELSEIF e_tipo_transaccion = '4' THEN

        SELECT
            COUNT(*)
        INTO
            v_total_registros
        FROM
            emi_t_outgoing
        WHERE
            ou_r1_cod_mar = e_marca
            AND ou_r1_tipo_tran = e_tipo_transaccion_val
            AND ou_r1_fec_oper BETWEEN e_fecha_desde AND e_fecha_hasta
            AND ou_r1_pan = e_numero_tarjeta;

        -- Manejo de “mostrar todos” si el límite inicial (e_limite) fue 0
        IF e_limite = 0 THEN
            SELECT 1 INTO v_total_paginas;
            SELECT v_total_registros INTO v_limite;
            SELECT 0 INTO v_offset;
        ELSE
            SELECT CEIL(v_total_registros / v_limite) INTO v_total_paginas;
        END IF;

        SELECT v_total_registros AS total, v_total_paginas AS paginas;

        -- Devolver registros de la página actual (Estándar 4: Sin SELECT *)
        SELECT
            ou_r1_cod_mar,          -- Código de Marca
            ou_r1_tipo_tran,        -- Tipo de Transacción
            ou_r1_pan,              -- Número de Tarjeta (PAN)
            ou_r1_fec_oper,         -- Fecha de Operación
            ou_monto,               -- Monto de la Transacción (Placeholder: Columna real)
            ou_otra_columna         -- Otra Columna Requerida (Placeholder: Columna real)
        FROM
            emi_t_outgoing
        WHERE
            ou_r1_cod_mar = e_marca
            AND ou_r1_tipo_tran = e_tipo_transaccion_val
            AND ou_r1_fec_oper BETWEEN e_fecha_desde AND e_fecha_hasta
            AND ou_r1_pan = e_numero_tarjeta
        ORDER BY
            ou_r1_fec_oper DESC
        LIMIT v_limite OFFSET v_offset;

    END IF;

END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_gtarjetaseg TO 'admin'@'%';