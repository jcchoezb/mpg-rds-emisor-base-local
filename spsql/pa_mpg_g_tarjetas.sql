/**********************************************************************
******/
/* Archivo: pa_mpg_g_tarjetas.sp */
/* Motor de Base: MYSQL */
/* Base de datos: DB_TC_ODS_EMI */
/* Aplicacion: Migración CREDIMATIC */
/* Servidor: AWS */
/* Stored procedure: pa_mpg_g_tarjetas */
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
/* PROPOSITO: Realiza una busqueda general de tarjetas */
/**********************************************************************
******/
/* MODIFICACIONES: */
/**********************************************************************
******/
/* REF FECHA AUTOR RATIONAL */
/* 1 {19/9/2025} {Luber Torres} {GPR-6544} */
/* {Modificaciones en base a estandares} */
/**********************************************************************
******/


DROP PROCEDURE IF EXISTS pa_mpg_g_tarjetas;
DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_g_tarjetas`(IN e_calpart VARCHAR(4))
BEGIN
    DECLARE v_mensaje VARCHAR(500);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SELECT CONCAT('Error en SP pa_mpg_g_tarjetas: ', v_mensaje) AS error;
        RESIGNAL;
    END;

    SELECT 
        t.mp_pan AS tarjeta, 
        t.mp_identcli AS identificacion, 
        bb.eb_descripcion_estado AS estados,
        t.mp_calpart AS tipotar, 
        t.mp_cuenta AS codcuenta, 
        t.mp_identcli AS codcliente,
        p.p2_nombre AS nombre, 
        p.p2_apelli1 AS apellido1, 
        p.p2_apelli2 AS apellido2
    FROM 
        emi_t_medio_pago_tarjeta t
    JOIN 
        emi_t_dato_persona_fisica p 
        ON t.mp_identcli = p.p2_identcli
    LEFT JOIN 
        emi_t_hist_esta_cta_tarj t_hist 
        ON t.mp_pan = t_hist.he_tarj
    LEFT JOIN 
        emi_h_estado_ctatarj_bb bb 
        ON t_hist.he_est_act = bb.eb_id_estado
    WHERE 
        (t.mp_calpart = e_calpart OR e_calpart IS NULL OR e_calpart = '');
END;;

DELIMITER ;

grant execute on procedure pa_mpg_g_tarjetas to 'admin'@'%';

call pa_mpg_g_tarjetas(''); -- O T si solo se desea obtener las tarjetas titulares