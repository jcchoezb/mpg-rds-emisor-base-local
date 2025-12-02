/**********************************************************************
******/
/* Archivo: pa_mpg_cdbtarjeta.sp */
/* Motor de Base: MYSQL */
/* Base de datos: DB_TC_ODS_EMI */
/* Aplicacion: Migración CREDIMATIC */
/* Servidor: AWS */
/* Stored procedure: pa_mpg_cdbtarjeta */
/* Procesamiento: BATCH */
/* Ult.ControlTarea: GPR-5610 */
/* Disenado por: Iroute (Luber Torres) */
/* Fecha de escritura: 19/Sep/2025 */
/* Ult.Referencia: REF {N} */
/**********************************************************************
******/
/* IMPORTANTE */
/* "Este programa es parte de los paquetes bancarios propiedad de */
/* BANCO BOLIVARIANO S.A. */
/* Su uso no autorizado queda expresamente prohibido asi como */
/* cualquier alteracion o agregado hecho por alguno de sus */
/* usuarios sin el debido consentimiento por escrito de la */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante." */
/**********************************************************************
******/
/* PROPOSITO: Obtiene los datos básicos de una tarjeta */
/**********************************************************************
******/
/* MODIFICACIONES: */
/**********************************************************************
******/
/* REF FECHA AUTOR RATIONAL */
/* 1 {19/Sep/2025} {Luber Torres} {GPR-6544} */
/* {Refactorización en base a estandares y manejo de errores} */
/**********************************************************************
******/

DELIMITER ;;

DROP PROCEDURE IF EXISTS pa_mpg_cdbtarjeta;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cdbtarjeta(
    IN e_tarjeta VARCHAR(22)
)
BEGIN
    DECLARE v_mensaje VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
       GET DIAGNOSTICS CONDITION 1
           v_mensaje = MESSAGE_TEXT;
       SELECT CONCAT('Error en procedimiento: ', v_mensaje) AS error;
    END;

    SELECT 
       t.mp_pan            AS tarjeta,
       t.mp_calpart,
       t.mp_feccadtar,
       t.ta_indtaremv,
       t.mp_clamon,
       t.mp_fecalta,
       ht.he_est_act       AS estado_tarjeta,
       ht.he_fec_camb      AS fecha_cambio_estado_tarjeta,
       c.cu_cuenta,
       c.cu_indctaemp,
       c.cu_producto,
       c.cu_subprodu,
       c.ca_codcat,

       hc.he_est_act       AS estado_cuenta,
       hc.he_fec_camb      AS fecha_cambio_estado_cuenta,

       p.p1_identcli,

       COALESCE(
         NULLIF(TRIM(CONCAT_WS(' ', pf.p2_nombre, pf.p2_apelli1, pf.p2_apelli2)), ''),
         pj.p3_razsoc
       )                   AS nombre_cliente

    FROM emi_m_medio_pago_tarjeta t

    LEFT JOIN emi_t_hist_esta_cta_tarj ht 
           ON t.mp_pan = ht.he_tarj AND ht.he_tip_ent = 1
    LEFT JOIN emi_t_hist_esta_cta_tarj hc 
           ON t.mp_pan = hc.he_tarj AND hc.he_tip_ent = 0

    LEFT JOIN emi_m_cuenta_medio_pago c 
           ON t.mp_cuenta = c.cu_cuenta

    LEFT JOIN emi_t_dato_comun_persona p 
           ON t.mp_identcli = p.p1_identcli

    LEFT JOIN emi_t_dato_persona_fisica pf 
           ON p.p1_identcli = pf.p2_identcli
    LEFT JOIN emi_t_dato_persona_juri pj 
           ON p.p1_identcli = pj.p3_identcli

    WHERE t.mp_pan = e_tarjeta
    LIMIT 1;
END;;

DELIMITER ;

grant execute on procedure pa_mpg_cdbtarjeta to 'admin'@'%';

-- CALL pa_mpg_cdbtarjeta('5791036846041234');
