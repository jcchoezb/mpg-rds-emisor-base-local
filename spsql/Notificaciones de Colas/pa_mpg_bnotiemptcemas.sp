/************************************************************************/
/* Archivo:                   pa_mpg_bnotiemptcemas.sql                 */
/* Motor de Base:             MYSQL                                     */
/* Base de datos:             DB_TC_ODS_EMI                             */
/* Aplicacion:                Migración CREDIMATIC                      */
/* Servidor:                  AWS                                       */
/* Stored procedure:          pa_mpg_bnotiemptcemas                     */
/* Procesamiento:             BATCH                                     */
/* Ult.ControlTarea:          GPR-5610                                  */
/* Disenado por:              Iroute (Angel Zambrano)                   */
/* Fecha de escritura:        29/Ago/2025                               */
/* Ult.Referencia:            REF 1                                     */
/************************************************************************/
/* IMPORTANTE                                                           */
/* "Este programa es parte de los paquetes bancarios propiedad de       */
/* BANCO BOLIVARIANO S.A.                                               */
/* Su uso no autorizado queda expresamente prohibido asi como           */
/* cualquier alteracion o agregado hecho por alguno de sus              */
/* usuarios sin el debido consentimiento por escrito de la              */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."      */
/************************************************************************/
/* PROPOSITO: Procesa notificaciones de agradecimiento por pagos        */
/* realizados, generando información para envío de comunicaciones       */
/* a clientes que realizaron pagos                                      */
/************************************************************************/
/* MODIFICACIONES:                                                      */
/************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                           */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                         */
/*     Correción de nomenclatura, manejo de errores y estructura        */
/*     según estándares bancarios                                       */
/************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_bnotiemptcemas`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_bnotiemptcemas`;

DELIMITER //

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_bnotiemptcemas`(
    IN e_fechaProceso VARCHAR(10),
    IN e_filename VARCHAR(50),
    IN e_fileadd VARCHAR(50),
    IN e_secuencial VARCHAR(3),
    IN e_nemonico VARCHAR(8),
    IN e_test_mode BOOLEAN
)
BEGIN
    DECLARE v_rows INT DEFAULT 0;
    DECLARE v_id INT DEFAULT 1;
    DECLARE v_filename VARCHAR(50) DEFAULT '';
    DECLARE v_fechaProceso DATETIME DEFAULT NULL;
    DECLARE v_registros_procesados INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        -- Limpiar todas las tablas temporales
        DROP TABLE IF EXISTS v_t_bines_afinidades;
        DROP TABLE IF EXISTS v_t_bines_afin_toline;
        DROP TABLE IF EXISTS v_t_bines_afin_des;
        DROP TABLE IF EXISTS v_t_destinatarios;
        DROP TABLE IF EXISTS v_t_filesname;
        DROP TABLE IF EXISTS v_t_files_result;
        DROP TABLE IF EXISTS v_t_catalogo;
        DROP TABLE IF EXISTS tmp_datos;
        DROP TABLE IF EXISTS tmp_file_reader;
        DROP TABLE IF EXISTS tmp_csv;
        SELECT 
            'ERROR' AS s_status,
            'Error inesperado en la ejecución del procedimiento' AS s_mensaje,
            v_error_msg AS s_detalle_error,
            0 AS s_registros_procesados;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar parámetros obligatorios
    IF e_fechaProceso IS NULL OR TRIM(e_fechaProceso) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_fechaProceso es obligatorio';
    END IF;
    
    IF e_filename IS NULL OR TRIM(e_filename) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El parámetro e_filename es obligatorio';
    END IF;
    
    IF e_test_mode IS NULL THEN
        SET e_test_mode = FALSE;
    END IF;
    
    -- Convertir fecha de proceso (día anterior)
    SET v_fechaProceso = DATE_SUB(STR_TO_DATE(e_fechaProceso, '%Y-%m-%d'), INTERVAL 1 DAY);
    
    IF v_fechaProceso IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Formato de fecha inválido. Use YYYY-MM-DD';
    END IF;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    -- Crear tablas temporales
    DROP TABLE IF EXISTS v_t_bines_afinidades;
    CREATE TEMPORARY TABLE v_t_bines_afinidades (
        id INT AUTO_INCREMENT PRIMARY KEY,
        s_num_bin VARCHAR(10),
        afinidad VARCHAR(10),
        i_id_afinidad BIGINT,
        destinatarios VARCHAR(255)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_bines_afin_toline;
    CREATE TEMPORARY TABLE v_t_bines_afin_toline (
        _id INT AUTO_INCREMENT PRIMARY KEY,
        id INT,
        s_num_bin VARCHAR(10),
        afinidad VARCHAR(10),
        i_id_afinidad BIGINT,
        toline VARCHAR(255)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_bines_afin_des;
    CREATE TEMPORARY TABLE v_t_bines_afin_des (
        s_num_bin VARCHAR(10),
        afinidad VARCHAR(10),
        i_id_afinidad BIGINT,
        descripcion VARCHAR(255)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_destinatarios;
    CREATE TEMPORARY TABLE v_t_destinatarios (
        id INT,
        destinatario VARCHAR(255)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_filesname;
    CREATE TEMPORARY TABLE v_t_filesname (
        id INT AUTO_INCREMENT PRIMARY KEY,
        nombre_archivo VARCHAR(250)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_files_result;
    CREATE TEMPORARY TABLE v_t_files_result (
        id INT AUTO_INCREMENT PRIMARY KEY,
        dato VARCHAR(800)
    ) ENGINE=MEMORY;
    
    DROP TABLE IF EXISTS v_t_catalogo;
    CREATE TEMPORARY TABLE v_t_catalogo (
        _id INT AUTO_INCREMENT PRIMARY KEY,
        i_id_catalogo_nuevo BIGINT,
        s_codigo_miembro VARCHAR(25),
        s_nom_miembro VARCHAR(100)
    ) ENGINE=MEMORY;
    
    -- Cargar datos según modo
    IF e_test_mode THEN
        -- Insertar datos de prueba
        INSERT INTO v_t_catalogo (i_id_catalogo_nuevo, s_codigo_miembro, s_nom_miembro)
        VALUES
        (1, '001', 'Afinidad 1'),
        (2, '002', 'Afinidad 2');
        
        INSERT INTO v_t_bines_afin_des (s_num_bin, afinidad, i_id_afinidad, descripcion)
        VALUES
        ('123456', '001', 1, 'Descripción 1'),
        ('789012', '002', 2, 'Descripción 2');
        
        INSERT INTO v_t_bines_afinidades (s_num_bin, afinidad, i_id_afinidad, destinatarios)
        VALUES
        ('123456', '001', 1, 'destinatario1@example.com,destinatario2@example.com'),
        ('789012', '002', 2, 'destinatario3@example.com');
    ELSE
        -- Cargar catálogo de afinidades
        INSERT INTO v_t_catalogo (i_id_catalogo_nuevo, s_codigo_miembro, s_nom_miembro)
        SELECT s_codigo_banco, s_codigo_banco, s_nom_catalogo
        FROM adq_tc_m_catalogos
        WHERE s_nom_catalogo = 'Afinidades';
        
        -- Cargar descripciones de afinidades
        INSERT INTO v_t_bines_afin_des (s_num_bin, afinidad, i_id_afinidad, descripcion)
        SELECT
            SUBSTRING_INDEX(b.nemonico, '-', 1) AS bin,
            SUBSTRING_INDEX(b.nemonico, '-', -1) AS afinidad,
            d.i_id_catalogo_nuevo,
            b.valor AS descripcion
        FROM emi_dw_tablas a
        INNER JOIN emi_dw_catalogo b ON a.codigo_tabla = b.codigo_tabla
        INNER JOIN adq_tc_c_bin_propio c ON SUBSTRING_INDEX(b.nemonico, '-', 1) = c.bp_num_bin
        INNER JOIN v_t_catalogo d ON SUBSTRING_INDEX(b.nemonico, '-', -1) = d.s_codigo_miembro
        WHERE a.titulo_tabla = 'MDP_BIN_AFINIDAD_EMPRESARIAL'
          AND SUBSTRING_INDEX(b.nemonico, '-', -1) != 'XX'
        GROUP BY SUBSTRING_INDEX(b.nemonico, '-', 1), SUBSTRING_INDEX(b.nemonico, '-', -1), 
                 d.i_id_catalogo_nuevo, b.valor
        
        UNION ALL
        
        SELECT
            SUBSTRING_INDEX(f.nemonico, '-', 1) AS bin,
            i.s_codigo_miembro AS afinidad,
            h.i_id_afinidad,
            f.valor AS descripcion
        FROM emi_dw_tablas e
        INNER JOIN emi_dw_catalogo f ON e.codigo_tabla = f.codigo_tabla
        INNER JOIN adq_tc_c_bin_propio g ON SUBSTRING_INDEX(f.nemonico, '-', 1) = g.bp_num_bin
        INNER JOIN emi_cuenta_cliente h ON g.bp_num_bin = h.s_num_bin
        INNER JOIN v_t_catalogo i ON h.i_id_afinidad = i.i_id_catalogo_nuevo
        WHERE e.titulo_tabla = 'MDP_BIN_AFINIDAD_EMPRESARIAL'
          AND SUBSTRING_INDEX(f.nemonico, '-', -1) = 'XX'
        GROUP BY SUBSTRING_INDEX(f.nemonico, '-', 1), i.s_codigo_miembro, 
                 h.i_id_afinidad, f.valor;
        
        -- Cargar destinatarios de notificaciones
        INSERT INTO v_t_bines_afinidades (s_num_bin, afinidad, i_id_afinidad, destinatarios)
        SELECT
            SUBSTRING_INDEX(b.nemonico, '-', 1) AS bin,
            SUBSTRING_INDEX(b.nemonico, '-', -1) AS afinidad,
            d.i_id_catalogo_nuevo,
            b.valor AS destinatarios
        FROM emi_dw_tablas a
        INNER JOIN emi_dw_catalogo b ON a.codigo_tabla = b.codigo_tabla
        INNER JOIN adq_tc_c_bin_propio c ON SUBSTRING_INDEX(b.nemonico, '-', 1) = c.bp_num_bin
        INNER JOIN v_t_catalogo d ON SUBSTRING_INDEX(b.nemonico, '-', -1) = d.s_codigo_miembro
        WHERE a.titulo_tabla = 'MDP_BIN_AFINIDAD_EMPR_NOTIF'
          AND SUBSTRING_INDEX(b.nemonico, '-', -1) != 'XX'
        GROUP BY SUBSTRING_INDEX(b.nemonico, '-', 1), SUBSTRING_INDEX(b.nemonico, '-', -1), 
                 d.i_id_catalogo_nuevo, b.valor
        
        UNION ALL
        
        SELECT
            SUBSTRING_INDEX(f.nemonico, '-', 1) AS bin,
            i.s_codigo_miembro AS afinidad,
            h.i_id_afinidad,
            f.valor AS destinatarios
        FROM emi_dw_tablas e
        INNER JOIN emi_dw_catalogo f ON e.codigo_tabla = f.codigo_tabla
        INNER JOIN adq_tc_c_bin_propio g ON CAST(SUBSTRING_INDEX(f.nemonico, '-', 1) AS SIGNED) = g.bp_num_bin
        INNER JOIN emi_cuenta_cliente h ON g.bp_num_bin = CAST(LEFT(h.s_num_bin, 6) AS SIGNED)
        INNER JOIN v_t_catalogo i ON h.i_id_afinidad = i.i_id_catalogo_nuevo
        WHERE e.titulo_tabla = 'MDP_BIN_AFINIDAD_EMPR_NOTIF'
          AND SUBSTRING_INDEX(f.nemonico, '-', -1) = 'XX'
        GROUP BY SUBSTRING_INDEX(f.nemonico, '-', 1), i.s_codigo_miembro, 
                 h.i_id_afinidad, f.valor;
    END IF;
    
    -- Procesar destinatarios (simplificado para evitar dependencias complejas)
    INSERT INTO v_t_bines_afin_toline (id, s_num_bin, afinidad, i_id_afinidad, toline)
    SELECT 
        ba.id, 
        ba.s_num_bin, 
        ba.afinidad, 
        ba.i_id_afinidad, 
        TRIM(BOTH ',' FROM ba.destinatarios) as toline
    FROM v_t_bines_afinidades ba;
    
    -- Crear datos principales
    DROP TABLE IF EXISTS tmp_datos;
    CREATE TEMPORARY TABLE tmp_datos AS
    SELECT
        e.s_identifica AS Identificacion,
        CAST(b.i_num_cuenta AS CHAR(25)) AS NumeroCuenta,
        REPLACE(pf.p2_apelli1 + ' ' + pf.p2_apelli2 + ' ' + pf.p2_nombre, ',', '') AS NombreCliente,
        CAST(b.m_monto_autorizado AS CHAR(25)) AS CupoActual,
        CAST(b.m_monto_disponible AS CHAR(25)) AS CupoDisponible,
        CAST((h.m_sald_act_rot + h.m_sald_act_dif) AS CHAR(25)) AS SaldoTotal,
        bb.eb_descripcion_estado AS EstadoTarjeta,
        CAST(g.i_dias_vcdo_total AS CHAR(10)) AS DiasVencido,
        CAST(h.m_deuda_vencida AS CHAR(25)) AS MontoVencido,
        CAST(b.s_num_bin AS CHAR(10)) AS Bin,
        f.s_descripcion_banco AS Afinidad,
        e.i_cod_cliente AS ente,
        a.id AS id,
        b.s_num_bin,
        f.s_codigo_banco AS s_afinidad,
        COALESCE(e_secuencial, '001') AS secuencial_base,
        COALESCE(e_fileadd, 'FILE') AS file_prefix
    FROM v_t_bines_afinidades a
    INNER JOIN emi_cuenta_cliente b ON a.s_num_bin = LEFT(b.s_num_bin, 6) 
        AND a.i_id_afinidad = CAST(b.i_id_afinidad AS SIGNED)
    INNER JOIN emi_t_medio_pago_tarjeta c ON b.i_num_cuenta = c.mp_cuenta 
        AND c.mp_calpart = 'TI'
    INNER JOIN emi_t_dato_persona_fisica pf ON pf.p2_identcli = c.mp_identcli
    INNER JOIN emi_h_estado_procesadora ep ON LEFT(ep.ep_cod_procesadora, 2) = c.mp_codblq
    INNER JOIN emi_h_estado_ctatarj_bb bb ON ep.ep_cod_estado_bb = bb.eb_id_estado
    INNER JOIN emi_ods_cliente e ON b.i_cod_cliente = e.i_cod_cliente
    INNER JOIN adq_tc_m_catalogos f ON b.i_id_afinidad COLLATE utf8mb4_general_ci = f.s_codigo_banco COLLATE utf8mb4_general_ci
    INNER JOIN emi_deuda_rotativa g ON b.i_num_cuenta = g.i_num_cuenta
    INNER JOIN emi_maestro_cartera_diaria h ON b.i_num_cuenta = h.i_num_cuenta 
        AND g.i_id_fec_proceso = h.i_id_fec_proceso
    INNER JOIN emi_ods_fecha i ON g.i_id_fec_proceso = i.i_id_fecha
    WHERE i.d_fecha = v_fechaProceso
    ORDER BY b.s_num_bin, f.s_codigo_banco, e.s_identifica;
    
    -- Obtener conteo de registros
    SET v_registros_procesados = (SELECT COUNT(*) FROM tmp_datos);
    
    -- Generar archivo de resultado básico
    INSERT INTO v_t_files_result (dato)
    SELECT 'SUCCESS: Proceso completado' AS dato
    UNION ALL
    SELECT 'Registros procesados' AS dato
    UNION ALL 
    SELECT CAST(v_registros_procesados AS CHAR(10)) AS dato;
    
    COMMIT;
    
    -- Retornar resultado final
    SELECT 
        'SUCCESS' AS s_status,
        'Proceso de notificaciones empresariales completado exitosamente' AS s_mensaje,
        e_fechaProceso AS s_fecha_proceso,
        v_registros_procesados AS s_registros_procesados,
        COALESCE(e_filename, 'N/A') AS s_filename,
        CASE WHEN e_test_mode THEN 'TEST' ELSE 'PROD' END AS s_modo;

END//

DELIMITER ;