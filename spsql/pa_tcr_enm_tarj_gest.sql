USE db_tc_ods_emi;


CREATE DEFINER=`admin`@`%` PROCEDURE `pa_tcr_enm_tarj_gest`( IN i_fecha_proceso VARCHAR(10))
begin
	DECLARE v_char_mask CHAR(1);
    DECLARE v_num_mask INT;
    DECLARE v_num_bin INT;
    DECLARE v_fecha_proceso DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
     SET v_fecha_proceso = STR_TO_DATE(i_fecha_proceso, '%Y-%m-%d');
    SELECT pa_valor 
    INTO v_char_mask FROM adq_tc_m_parametros 
    WHERE pa_nombre='CHARMASK' LIMIT 1;
    SELECT pa_valor 
    INTO v_num_mask FROM adq_tc_m_parametros 
    WHERE pa_nombre='NUMMASK' LIMIT 1;
    SELECT pa_valor 
    INTO v_num_bin FROM adq_tc_m_parametros 
    WHERE pa_nombre='NUMBIN' LIMIT 1;
    START TRANSACTION;
    SET SQL_SAFE_UPDATES = 0;
    UPDATE  adq_t_gestiones_bb 
    SET ge_tarjeta=fn_enmascarar(1, v_char_mask, v_num_mask, v_num_bin, ge_tarjeta) 
    WHERE ge_feproc=v_fecha_proceso;
    SET SQL_SAFE_UPDATES = 1;
    COMMIT;
end