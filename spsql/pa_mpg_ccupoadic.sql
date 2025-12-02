/**********************************************************************
******/
/* Archivo: p_mpg_ccupoadic.sp */
/* Motor de Base: MYSQL */
/* Base de datos: DB_TC_ODS_EMI */
/* Aplicacion: Migración CREDIMATIC */
/* Servidor: AWS */
/* Stored procedure: p_mpg_ccupoadic */
/* Procesamiento: BATCH */
/* Ult.ControlTarea: GPR-5610 */
/* Disenado por: Iroute (Luber Torres) */
/* Fecha de escritura: 25/Ago/2025 */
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
/* PROPOSITO: Obtiene los cupos de tarjetas adicionales */
/**********************************************************************
******/
/* MODIFICACIONES: */
/**********************************************************************
******/
/* REF FECHA AUTOR RATIONAL */
/* 1 {19/Sep/2025} {Luber Torres} {GPR-6544} */
/* {Modificaciones en base a estandares} */
/**********************************************************************
******/

DELIMITER ;;

DROP PROCEDURE IF EXISTS pa_mpg_ccupoadic;;

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ccupoadic (
    IN e_numero_cuenta_principal VARCHAR(12)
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
        c.lc_limcrecta1 AS cupo,
        t.mp_pan AS numero_tarjeta_adicional,
        t.mp_feccadtar AS fecha_expiracion,
        ht.he_est_act AS codigo_estado, 
        est.eb_descripcion_estado AS descripcion_estado,
        ht.he_fec_camb AS fecha_cambio_estado_tarjeta,
        p.p1_numdoc AS numero_identificacion,
        CASE
            WHEN p.p1_tipper = 'F' 
                THEN CONCAT(pf.p2_nombre, ' ', pf.p2_apelli1, ' ', IFNULL(pf.p2_apelli2, ''))
            WHEN p.p1_tipper = 'J' 
                THEN pj.p3_razsoc
        END AS nombre_cliente
    FROM emi_t_medio_pago_tarjeta t
    LEFT JOIN emi_t_hist_esta_cta_tarj ht 
           ON t.mp_pan = ht.he_tarj 
          AND ht.he_tip_ent = 1
    LEFT JOIN emi_h_estado_ctatarj_bb est 
           ON ht.he_est_act = est.eb_cod_estado_bb
    LEFT JOIN emi_t_limite_cuenta c 
           ON t.mp_cuenta = c.lc_cuenta
    LEFT JOIN emi_t_dato_comun_persona p 
           ON t.mp_identcli = p.p1_identcli
    LEFT JOIN emi_t_dato_persona_fisica pf 
           ON p.p1_identcli = pf.p2_identcli
    LEFT JOIN emi_t_dato_persona_juri pj 
           ON p.p1_identcli = pj.p3_identcli
    WHERE 
        c.lc_cuenta = e_numero_cuenta_principal
        AND t.mp_calpart = 'TI';

END;;

DELIMITER ;

grant execute on procedure pa_mpg_ccupoadic to 'admin'@'%';

-- Ejemplo de llamada:
-- CALL pa_mpg_ccupoadic('5791036846041234');