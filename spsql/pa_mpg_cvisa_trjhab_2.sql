USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cvisa_trjhab_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cvisa_trjhab_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE 
)
BEGIN
    -- Variables
    DECLARE v_codmar CHAR(1);
    DECLARE v_inddebcre CHAR(10);
    DECLARE v_codestcta CHAR(2);
    DECLARE v_indsitcta CHAR(1);
    -- Obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'CODMAR_MAST'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_ALL'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODESTCTA_OPE'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDSITCTA_ACT'  THEN pa_valor END)
    INTO v_codmar, v_inddebcre, v_codestcta, v_indsitcta
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    WHERE MP.mp_codmar = v_codmar
        AND MP.mp_fecalta <= e_FechaFin
        AND MP.mp_feccadtar >= e_FechaInicio
        AND FIND_IN_SET(MP.mp_inddebcre, v_inddebcre)
        AND CU.cu_codestcta = v_codestcta
        AND CU.cu_indsitcta = v_indsitcta;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cvisa_trjhab_2 TO 'admin'@'%';
