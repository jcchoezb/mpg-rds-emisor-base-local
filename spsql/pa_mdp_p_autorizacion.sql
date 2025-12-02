
/************************************************************************/
/* Archivo:            pa_mdp_p_autorizacion.sp                       */
/* Motor de Base:      ODS                                              */
/* Base de datos:      db_tc_ods                                         */
/* Servidor:           HP-ACT                                            */
/* Aplicacion:         MDP                                               */
/* Stored procedure:   pa_mdp_p_autorizacion                           */
/* Procesamiento:      BATCH                                             */
/* Ult.ControlTarea:   R-EROTEF-AP-SGC00047192                           */
/* Ult.Referencia:     REF 3                                             */
/* Disenado por:       IRoute Solutions                                  */
/* Fecha de escritura: 27/DIC/2024                                       */
/************************************************************************/
/*                   IMPORTANTE          */
/* Este programa es parte de los paquetes bancarios propiedad de   */
/* "BANCO BOLIVARIANO C.A."                                        */
/* Su uso no autorizado queda expresamente prohibido asi como      */
/* cualquier alteracion o agregado hecho por alguno de sus         */
/* usuario sin el debido consentimiento por escrito de la          */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante   */
/************************************************************************/
/* PROPOSITO:                                                           */
/*       Preparar los datos provenientes de Ods vs_t_logs_autorizaciones*/
/*       para la replicacion de sybase tc_autoriza_bb                   */
/************************************************************************/
/*  MODIFICACIONES                                                      */
/************************************************************************/
/*  REF   FECHA             AUTOR                           TAREA       */
/*    1   27/DIC/2024       aZambrano              EROTEF-AP-SGC0004713 */
/*        Emisión inicial                                               */
/*    2   23/ABR/2025       Luis Zapatier          Actualización        */
/************************************************************************/


use db_tc_ods;

DELIMITER $$

DROP PROCEDURE IF EXISTS pa_mdp_p_map_autorizacion$$

CREATE PROCEDURE pa_mdp_p_map_autorizacion()
BEGIN
DECLARE v_marca VARCHAR(10);
DECLARE v_fecha_actual DATETIME DEFAULT NOW();
DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
    ROLLBACK;
    DELETE FROM tc_autoriza_bb WHERE tz_fecha_proceso = v_fecha_actual;
END;
    START TRANSACTION;
    DROP TABLE IF EXISTS tc_autoriza_bb;
    CREATE TABLE IF NOT EXISTS tc_autoriza_bb (
    tz_fecha_proceso DATETIME(3),
    tz_fecha_compra DATETIME(3),
    tz_nu_tarj VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_fecha_expira VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_tipo_autor VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_mone_fuente VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_monto_fuente DECIMAL(17,2),
    tz_mone_desti VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_monto_desti DECIMAL(17,2),
    tz_cod_autor VARCHAR(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_cod_resp VARCHAR(2) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_cod_resp_int VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_tipo_trx VARCHAR(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_cod_giro VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_ind_force VARCHAR(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_ciudad VARCHAR(15) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_pais VARCHAR(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_tipo_consu VARCHAR(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_num_meses VARCHAR(3) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_identifica VARCHAR(2) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_bin_adq VARCHAR(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_codigo VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_nombre VARCHAR(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_usuario VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_estacion VARCHAR(15) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_modo_capt VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_emisor VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_grupo_emi VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_limi_bloqueo INT,
    tz_excep INT,
    tz_puerto_pos VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_empresa VARCHAR(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_dato1 VARCHAR(14) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_dato2 VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_clave_tarjeta VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_cuenta INT,
    tz_indicador_cvv CHAR(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_empresa_emisor INT,
    tz_indicador_cargo CHAR(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    tz_id_unico_autor INT,
    tz_audit_sistema VARCHAR(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
    PRIMARY KEY (tz_id_unico_autor),
    KEY idx_fecha_proceso (tz_fecha_proceso),
    KEY idx_nu_tarj (tz_nu_tarj)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

    SELECT v_fecha_actual AS debug_fecha_proceso;
    INSERT INTO tc_autoriza_bb (
    tz_fecha_proceso,
    tz_fecha_compra,
    tz_nu_tarj,
    tz_fecha_expira,
    tz_tipo_autor,
    tz_mone_fuente,
    tz_monto_fuente,
    tz_mone_desti,
    tz_monto_desti,
    tz_cod_autor,
    tz_cod_resp,
    tz_cod_resp_int,
    tz_tipo_trx,
    tz_cod_giro,
    tz_ind_force,
    tz_ciudad,
    tz_pais,
    tz_tipo_consu,
    tz_num_meses,
    tz_identifica,
    tz_bin_adq,
    tz_codigo,
    tz_nombre,
    tz_usuario,
    tz_estacion,
    tz_modo_capt,
    tz_emisor,
    tz_grupo_emi,
    tz_limi_bloqueo,
    tz_excep,
    tz_puerto_pos,
    tz_empresa,
    tz_dato1,
    tz_dato2,
    tz_clave_tarjeta,
    tz_cuenta,
    tz_indicador_cvv,
    tz_empresa_emisor,
    tz_indicador_cargo,
    tz_id_unico_autor,
    tz_audit_sistema
    )
    SELECT
        v_fecha_actual,
        vi_fechahora,
        CONCAT(
            SUBSTRING(vi_c2_tarjeta,3,6),
            '000000',
            SUBSTRING(vi_c2_tarjeta,15)
        ),
        vi_c14_exp_date,
        vi_msgType
        CASE
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 1 THEN (
                SELECT s_descripcion_banco
                FROM adq_tc_m_catalogos
                WHERE i_id_catalogo = 99999994
                AND s_codigo_banco COLLATE utf8mb4_general_ci = mc_c50_currency_code_settlement
                LIMIT 1
            )
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 2 THEN (
                SELECT s_descripcion_banco
                FROM adq_tc_m_catalogos
                WHERE i_id_catalogo = 99999994
                AND s_codigo_banco COLLATE utf8mb4_general_ci = vi_c49_currency_code
                LIMIT 1
            )
            ELSE ''
        END,
        vi_c4_monto,
       COALESCE( (
            SELECT s_descripcion_banco from adq_tc_m_catalogos
            WHERE i_id_catalogo COLLATE utf8mb4_general_ci = 99999994
            AND s_codigo_banco COLLATE utf8mb4_general_ci = vi_c51_currency_code_cardbill
        ),''),
        vi_c5_monto_settlement,

        SUBSTRING(vi_c38_autorizacion,1,6),
        
        vi_c39_resp_code,
        vi_codigo_respuesta,
        CONCAT(SUBSTRING(vi_c3_proccode,1,2),'_',(
             SELECT mp_codmar
            FROM emi_t_medio_pago_tarjeta
            WHERE mp_pan = vi_c2_tarjeta
            LIMIT 1
        )),
        vi_c18_merchant_type,
        'N',
        CASE
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 1 THEN (
                SUBSTRING(vi_c43_card_acceptor_name_loc,26,13)
            )
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 2 THEN (
                SUBSTRING(vi_c43_card_acceptor_name_loc,26,12)
            )
            ELSE vi_c49_currency_code
        END,
         CASE
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 1 THEN (
                SUBSTRING(vi_c43_card_acceptor_name_loc,39,2)
            )
            WHEN (
                SELECT mp_codmar
                FROM emi_t_medio_pago_tarjeta
                WHERE mp_pan = vi_c2_tarjeta
                LIMIT 1
            ) = 2 THEN (
                SUBSTRING(vi_c43_card_acceptor_name_loc,38,3)
            )
            ELSE vi_c49_currency_code
        END,
        CASE
            WHEN mc_c112_additional_data > 0 THEN 'Diferido'
            ELSE 'Normal'
        END,
        SUBSTRING(mc_c112_additional_data,1,2),
        NULL,
        vi_c32_acq_inst_id,
        vi_c42_card_acceptor_id,
        SUBSTRING(vi_c43_card_acceptor_name_loc,1,25),
        vi_canal,
        vi_c41_terminal_id,
        (
            SELECT s_descripcion_banco from adq_tc_m_catalogos
            WHERE i_id_catalogo=43405
            and s_codigo_banco COLLATE utf8mb4_general_ci = vi_pos_entry_mode LIMIT 1
        ),
        NULL, /*Pendiente*/
        vi_tipo_emisor,
        NULL, /*Pendiente*/
        NULL,
        au_idterm,
        '001',
        vi_ECI,
        (
            SELECT s_descripcion_banco 
            from adq_tc_m_catalogos
            WHERE i_id_catalogo=99999994
            AND s_codigo_banco=vi_pais_adquirente
        ),
        CONCAT(
            SUBSTRING(vi_c2_tarjeta, 1, 6),
            LPAD(
                (SELECT mc_cuenta FROM vs_emi_m_cliente_cuenta WHERE mc_pan = vi_c2_tarjeta LIMIT 1),
                6, '0'
            ),
            RIGHT(vi_c2_tarjeta, 4)
        ),
        COALESCE((SELECT mc_cuenta from vs_emi_m_cliente_cuenta  WHERE mc_pan=vi_c2_tarjeta LIMIT 1),NULL), /* mc_cuenta*/
        vi_ind_cvv, 
        '001',
        vi_indicador_recurrente,
        vi_c37_reference_number,
        vi_c11_audit_number
    FROM vs_t_logs_autorizaciones
    LEFT JOIN emi_t_autoriza_pte
        ON vi_cuenta = au_cuenta
        AND vi_c2_tarjeta = au_pan
        AND vi_c38_autorizacion = au_numaut;
    COMMIT;
    COMMIT;

    SHOW WARNINGS;
    SELECT COUNT(*) AS row_count_stage
    FROM tc_autoriza_bb
    WHERE tz_fecha_proceso = v_fecha_actual;

END$$

DELIMITER;
-- select * from t_vs_t_logs_autorizaciones;


-- select vi_c51_currency_code_cardbill from t_s_t_logs_autorizaciones;


-- CALL pa_mdp_p_map_autorizacion();

-- select * from tc_autoriza_bb_stage;
-- SELECT * from adq_tc_m_catalogos

-- SELECT vi_c2_tarjeta from t_vs_t_logs_autorizaciones;

-- select * from emi_t_cliente_cuen

-- select mc_pan from vs_emi_m_cliente_cuenta

-- select * from vs_emi_m_cliente_cuenta where mc_pan='6705571433573626430234';

-- select vi_c14_exp_date from t_vs_t_logs_autorizaciones;