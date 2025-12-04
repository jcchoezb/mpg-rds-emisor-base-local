/***********************************************************************/
/* Archivo:                   pa_mpg_c_gestiones.sql                   */
/* Motor de Base:             MYSQL                                    */
/* Base de datos:             DB_TC_ODS_EMI                            */
/* Aplicacion:                Migración CREDIMATIC                     */
/* Servidor:                  AWS                                      */
/* Stored procedure:          pa_mpg_c_gestiones                       */
/* Procesamiento:             BATCH                                    */
/* Ult.ControlTarea:          GPR-5610                                 */
/* Disenado por:              Iroute (Angel Zambrano)                  */
/* Fecha de escritura:        29/Ago/2025                              */
/* Ult.Referencia:            REF 1                                    */
/***********************************************************************/
/* IMPORTANTE                                                          */
/* "Este programa es parte de los paquetes bancarios propiedad de      */
/* BANCO BOLIVARIANO S.A.                                              */
/* Su uso no autorizado queda expresamente prohibido asi como          */
/* cualquier alteracion o agregado hecho por alguno de sus             */
/* usuarios sin el debido consentimiento por escrito de la             */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."     */
/***********************************************************************/
/* PROPOSITO: Consulta de gestiones con filtros múltiples y            */
/* paginación, incluyendo información adicional del cliente y          */
/* retornando múltiples resultsets                                     */
/***********************************************************************/
/* MODIFICACIONES:                                                     */
/***********************************************************************/
/* REF FECHA      AUTOR              RATIONAL                          */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                        */
/*     Correción de nomenclatura, manejo de errores y estructura       */
/*     según estándares bancarios                                      */
/***********************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_gestiones`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_c_gestiones`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_gestiones`(
    IN  e_ge_cuenta      VARCHAR(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    IN  e_ge_tarjeta     VARCHAR(22) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    IN  e_ge_tipogestion INT,
    IN  e_fecha_desde    VARCHAR(10),
    IN  e_fecha_hasta    VARCHAR(10),
    IN  e_page           INT,
    IN  e_page_size      INT,
    OUT s_total_registros INT,
    OUT s_mp_calpart      VARCHAR(32),
    OUT s_nombenred       VARCHAR(128)
)
BEGIN
    DECLARE v_offset           INT DEFAULT 0;
    
    DECLARE v_clave_generada   VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
    DECLARE v_cuenta_busqueda  VARCHAR(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
    DECLARE v_tarjeta_busqueda VARCHAR(22) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
    
    DECLARE v_fecha_desde_dt   DATE;
    DECLARE v_fecha_hasta_dt   DATE;

    -- Inicialización de parámetros
    SET s_total_registros = 0;
    SET s_mp_calpart     = '';
    SET s_nombenred      = '';

    SET e_page      = IFNULL(e_page, 1);
    SET e_page_size = IFNULL(e_page_size, 10);
    SET v_offset    = (e_page - 1) * e_page_size;

    SET v_cuenta_busqueda  = TRIM(IFNULL(e_ge_cuenta, ''));
    SET v_tarjeta_busqueda = TRIM(IFNULL(e_ge_tarjeta, ''));

    IF e_fecha_desde IS NOT NULL AND e_fecha_desde <> '' THEN
        SET v_fecha_desde_dt = STR_TO_DATE(e_fecha_desde, '%Y-%m-%d');
    END IF;
    
    IF e_fecha_hasta IS NOT NULL AND e_fecha_hasta <> '' THEN
        SET v_fecha_hasta_dt = STR_TO_DATE(e_fecha_hasta, '%Y-%m-%d');
    END IF;

    IF v_tarjeta_busqueda <> '' THEN
        SET v_clave_generada = CONCAT(
            LEFT(v_tarjeta_busqueda, 6),
            RIGHT(CONCAT('000000000', IFNULL(v_cuenta_busqueda, '')), 9),
            RIGHT(CONCAT('000', RIGHT(LEFT(v_tarjeta_busqueda, 11), 3)), 3),
            RIGHT(v_tarjeta_busqueda, 4)
        );
    ELSE
        SET v_clave_generada = NULL;
    END IF;

    SELECT
        ge.ge_id,
        DATE_FORMAT(ge.ge_fenaci, '%Y-%m-%d') AS ge_fenaci,
        ge.ge_tipogestion,
        ge.ge_descripcion,
        ge.ge_ejecutivo,
        ge.ge_tarjeta,
        ge.ge_clave_unica,
        ge.ge_cuenta,
        IFNULL(ge.ge_monto, 0.0) AS ge_monto
    FROM adq_t_gestiones_bb ge
    WHERE 
        (v_cuenta_busqueda = '' OR ge.ge_cuenta = v_cuenta_busqueda)
        AND 
        (
           v_tarjeta_busqueda = ''
           OR (v_clave_generada IS NOT NULL AND ge.ge_clave_unica = v_clave_generada)
           OR (ge.ge_tarjeta LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%'))
        )
        AND (e_ge_tipogestion IS NULL OR ge.ge_tipogestion = e_ge_tipogestion)
        AND (v_fecha_desde_dt IS NULL OR ge.ge_fenaci >= v_fecha_desde_dt)
        AND (v_fecha_hasta_dt IS NULL OR ge.ge_fenaci <= v_fecha_hasta_dt)
    ORDER BY ge.ge_fenaci DESC, ge.ge_id DESC
    LIMIT e_page_size OFFSET v_offset;

    SELECT COUNT(*) INTO s_total_registros
    FROM adq_t_gestiones_bb ge
    WHERE 
        (v_cuenta_busqueda = '' OR ge.ge_cuenta = v_cuenta_busqueda)
        AND 
        (
           v_tarjeta_busqueda = ''
           OR (v_clave_generada IS NOT NULL AND ge.ge_clave_unica = v_clave_generada)
           OR (ge.ge_tarjeta LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%'))
        )
        AND (e_ge_tipogestion IS NULL OR ge.ge_tipogestion = e_ge_tipogestion)
        AND (v_fecha_desde_dt IS NULL OR ge.ge_fenaci >= v_fecha_desde_dt)
        AND (v_fecha_hasta_dt IS NULL OR ge.ge_fenaci <= v_fecha_hasta_dt);


    
    SELECT 
        IFNULL(mp.mp_calpart, ''), 
        IFNULL(mp.mp_nombenred, '')
    INTO s_mp_calpart, s_nombenred
    FROM emi_t_medio_pago_tarjeta mp
    WHERE 
        (v_cuenta_busqueda <> '' AND mp.mp_cuenta = v_cuenta_busqueda COLLATE utf8mb4_0900_ai_ci)
        OR 
        (v_tarjeta_busqueda <> '' AND mp.mp_pan = v_tarjeta_busqueda COLLATE utf8mb4_0900_ai_ci)
    LIMIT 1;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_c_gestiones` TO `admin`@`%`;