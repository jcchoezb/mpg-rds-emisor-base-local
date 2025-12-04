/****************************************************************************/
/*	Archivo:			pa_mpg_t_cambioestado.sp                            */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_t_cambioestado                               */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6531                                            */
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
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
/*	PROPOSITO:	Realiza el cambio de estado de una cuenta o tarjeta,       */
/*              registrando el nuevo historial según reglas de negocio.      */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                   RATIONAL                      */
/*  1    25/Ago/2025  Iroute (Stalin Consuegra)    GPR-6531                 */
/*       Creación inicial del SP corregido según estándares                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_t_cambioestado;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_t_cambioestado;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_t_cambioestado(
    IN e_cuenta VARCHAR(20),
    IN e_tarjeta VARCHAR(20),
    IN e_tipo_ent TINYINT,
    IN e_nuevo_estado INT
)
BEGIN
    -- ------------------------------------------------------------------
    -- DECLARACIONES
    -- ------------------------------------------------------------------
    DECLARE v_existe_cta_tarj INT;
    DECLARE v_est_actual_id INT;
    DECLARE v_cat_actual TINYINT;
    DECLARE v_cat_nuevo TINYINT;
    DECLARE v_desc_actual VARCHAR(255);
    DECLARE v_desc_nuevo VARCHAR(255);
    DECLARE v_es_temporal_desb TINYINT;
    DECLARE v_cta_sel VARCHAR(20);
    DECLARE v_tarj_sel VARCHAR(20);

    DECLARE v_status VARCHAR(30);
    DECLARE v_mensaje TEXT;
    DECLARE v_id_tx BIGINT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- ------------------------------------------------------------------
    -- VALIDACIÓN DE PARÁMETROS
    -- ------------------------------------------------------------------
    IF e_tipo_ent NOT IN (0,1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de entidad inválido. Solo 0=CUENTA, 1=TARJETA.';
    END IF;

    IF e_nuevo_estado IS NULL OR e_nuevo_estado <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nuevo estado inválido.';
    END IF;

    IF e_tipo_ent = 0 AND (e_cuenta IS NULL OR TRIM(e_cuenta)='') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cuenta requerida.';
    END IF;

    IF e_tipo_ent = 1 AND (e_tarjeta IS NULL OR TRIM(e_tarjeta)='') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarjeta requerida.';
    END IF;

    -- ------------------------------------------------------------------
    -- VALIDAR ESTADO NUEVO
    -- ------------------------------------------------------------------
    SELECT eb_estado, eb_descripcion_estado
    INTO v_cat_nuevo, v_desc_nuevo
    FROM emi_h_estado_ctatarj_bb
    WHERE eb_id_estado = e_nuevo_estado
      AND eb_tipo_producto = e_tipo_ent
      AND eb_estado_registro = 0
    LIMIT 1;

    IF v_cat_nuevo IS NULL THEN
        SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'El nuevo estado no existe para el tipo de entidad.';
    END IF;

    -- ------------------------------------------------------------------
    -- VALIDAR EXISTENCIA CUENTA / TARJETA
    -- ------------------------------------------------------------------
    IF e_tipo_ent = 0 THEN
        SELECT COUNT(*), MIN(mp_pan)
        INTO v_existe_cta_tarj, v_tarj_sel
        FROM emi_t_medio_pago_tarjeta
        WHERE mp_cuenta = e_cuenta;

        SET v_cta_sel = e_cuenta;

    ELSE
        SELECT COUNT(*), MIN(mp_cuenta)
        INTO v_existe_cta_tarj, v_cta_sel
        FROM emi_t_medio_pago_tarjeta
        WHERE mp_pan = e_tarjeta;

        SET v_tarj_sel = e_tarjeta;
    END IF;

    IF v_existe_cta_tarj = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cuenta o tarjeta no existe en el sistema.';
    END IF;

    -- ------------------------------------------------------------------
    -- OBTENER ESTADO ACTUAL
    -- ------------------------------------------------------------------
    SELECT h.he_est_act,
           bb.eb_estado,
           bb.eb_descripcion_estado
    INTO v_est_actual_id,
         v_cat_actual,
         v_desc_actual
    FROM emi_t_hist_esta_cta_tarj AS h
    INNER JOIN emi_h_estado_ctatarj_bb AS bb
       ON bb.eb_id_estado = h.he_est_act
    WHERE h.he_cta_tarj = v_cta_sel
      AND h.he_tarj = v_tarj_sel
      AND h.he_tip_ent = e_tipo_ent
      AND h.he_ult_est = 1
      AND h.he_est_reg = 1
      AND bb.eb_estado_registro = 0
    ORDER BY h.he_fec_camb DESC, h.he_id_tx DESC
    LIMIT 1;

    -- ------------------------------------------------------------------
    -- VALIDAR NO MISMO ESTADO
    -- ------------------------------------------------------------------
    IF v_est_actual_id = e_nuevo_estado THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La entidad ya se encuentra en el estado solicitado.';
    END IF;

    -- ------------------------------------------------------------------
    -- VALIDAR REGLAS DE TRANSICIÓN
    -- ------------------------------------------------------------------

    -- Desde estado cancelatorio
    IF v_cat_actual = 1 AND v_cat_nuevo IN (0,2) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No puede cambiar un estado cancelatorio hacia normal o bloqueo.';
    END IF;

    -- Validar desbloqueo permitido
    IF v_cat_actual = 2 AND v_cat_nuevo = 0 THEN
        SELECT (v_desc_actual LIKE '%temporal%' 
             OR v_desc_actual LIKE '%cliente%' 
             OR v_desc_actual LIKE '%preventiv%' 
             OR v_desc_actual LIKE '%ejecutivo%' 
             OR v_desc_actual LIKE '%entrega%' 
             OR v_desc_actual LIKE '%falta%')
        INTO v_es_temporal_desb;

        IF v_es_temporal_desb = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'El bloqueo actual no es desbloqueable.';
        END IF;
    END IF;

    -- ------------------------------------------------------------------
    -- ACTUALIZAR HISTORIALES
    -- ------------------------------------------------------------------
    UPDATE emi_t_hist_esta_cta_tarj
    SET he_ult_est = 0,
        he_usr_mod = 'pa_mpg_t_cambioestado',
        he_fec_mod = NOW()
    WHERE he_cta_tarj = v_cta_sel
      AND he_tarj = v_tarj_sel
      AND he_tip_ent = e_tipo_ent
      AND he_ult_est = 1
      AND he_est_reg = 1;

    -- ------------------------------------------------------------------
    -- INSERTAR NUEVO ESTADO
    -- ------------------------------------------------------------------
    INSERT INTO emi_t_hist_esta_cta_tarj (
        he_tip_ent, he_tarj, he_cta_tarj,
        he_est_act, he_fec_camb,
        he_usr_ing, he_fec_ing,
        he_est_reg, he_ult_est
    )
    VALUES (
        e_tipo_ent, v_tarj_sel, v_cta_sel,
        e_nuevo_estado, NOW(),
        'pa_mpg_t_cambioestado', NOW(),
        1, 1
    );

    SELECT LAST_INSERT_ID() INTO v_id_tx;

    -- ------------------------------------------------------------------
    -- RESPUESTA FINAL
    -- ------------------------------------------------------------------
    SELECT 
        'SUCCESS' AS status,
        CONCAT('Cambio de estado de "', COALESCE(v_desc_actual,'N/A'),
               '" a "', v_desc_nuevo, '"') AS mensaje,
        v_id_tx AS id_transaccion,
        v_cta_sel AS cuenta,
        CASE WHEN e_tipo_ent = 1 THEN 'TARJETA_OCULTA' ELSE NULL END AS tarjeta,
        NOW() AS fecha_procesamiento;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_t_cambioestado TO 'admin'@'%';