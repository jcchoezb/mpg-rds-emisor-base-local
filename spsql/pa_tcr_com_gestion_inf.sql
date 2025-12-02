USE db_tc_ods_emi;


CREATE DEFINER=`admin`@`%` PROCEDURE `pa_trc_com_gestion_inf`(IN i_fecha_proceso varchar(10))
BEGIN
    DECLARE v_fecha_proceso DATE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET v_fecha_proceso = STR_TO_DATE(i_fecha_proceso, '%Y-%m-%d');

    START TRANSACTION;
    SET SQL_SAFE_UPDATES = 0;
    UPDATE adq_t_gestiones_bb b
    INNER JOIN emi_t_medio_pago_tarjeta c 
    ON b.ge_tarjeta = c.mp_pan
    SET b.ge_cuenta = c.mp_cuenta,b.ge_clave_unica= CONCAT(
            LEFT(c.mp_pan, 6),
            RIGHT(CONCAT('000000000', CAST(c.mp_cuenta AS CHAR(10))), 7),
            RIGHT(CONCAT('000', RIGHT(LEFT(c.mp_pan, 11), 3)), 3),
            RIGHT(c.mp_pan, 4)
        )
    WHERE b.ge_feproc = v_fecha_proceso;
    SET SQL_SAFE_UPDATES = 1;
    COMMIT;
END