DELIMITER $$
CREATE PROCEDURE `pa_mpg_c_tar_numtar`(
    IN numero_tarjeta VARCHAR(20),
    IN calpart VARCHAR(4)
    )
BEGIN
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
    ON 
        t.mp_identcli = p.p2_identcli
    LEFT JOIN 
        emi_t_hist_esta_cta_tarj t_hist 
    ON 
        t.mp_pan = t_hist.he_tarj
    LEFT JOIN 
        emi_h_estado_ctatarj_bb bb 
    ON 
        t_hist.he_est_act = bb.eb_id_estado
    WHERE 
        t.mp_pan = numero_tarjeta
	AND (t.mp_calpart = calpart OR calpart IS NULL OR calpart = '');
END$$
DELIMITER ;

CALL sp_tarjetas_por_numtar('5791036846041234', null);