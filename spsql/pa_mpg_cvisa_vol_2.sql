USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cvisa_vol_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cvisa_vol_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE 
)
BEGIN
    -- Variables
    DECLARE v_tipofac CHAR(3);
    DECLARE v_indnorcor CHAR(1);
    DECLARE v_indmovanu CHAR(1);
    DECLARE v_indret CHAR(1);
    DECLARE v_inddebcre CHAR(1);
    DECLARE v_codmar CHAR(1);

    -- Obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'TIPOFAC_EIGHT'     THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDNORCOR_NOR'     THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDMOVANU_NOR'    THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDRET_NOR'          THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_CRE'      THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODMAR_VISA'        THEN pa_valor END)
    INTO v_tipofac, v_indnorcor, v_indmovanu, v_indret, v_inddebcre, v_codmar
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT COUNT(DISTINCT OP.op_impfac)
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_medio_pago_tarjeta MP
        ON MP.mp_codent = OP.OP_codent
        AND MP.mp_cuenta = OP.OP_cuenta
        AND MP.mp_pan = OP.OP_pan
    WHERE OP.op_fecfac >= e_FechaInicio AND OP.op_fecfac <= e_FechaFin
        AND FIND_IN_SET(OP.op_tipofac, v_tipofac)
        AND OP.op_indnorcor = v_indnorcor
        AND OP.op_indmovanu = v_indmovanu
        AND OP.op_indret = v_indret
        AND OP.op_inddebcre = v_inddebcre
        AND MP.mp_codmar = v_codmar;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cvisa_vol_2 TO 'admin'@'%';
