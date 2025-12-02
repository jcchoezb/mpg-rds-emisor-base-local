USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cvisa_trjacts_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cvisa_trjacts_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE 
)
BEGIN
    -- Variables
    DECLARE v_codmar CHAR(1);
    DECLARE v_indsitcta CHAR(1);

    -- Obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'CODMAR_VISA'     THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDSITCTA_ACT'  THEN pa_valor END)
    INTO v_codmar, v_indsitcta
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_plastico_cuenta PC
        ON MP.mp_codent = PC.pc_codent
        AND MP.mp_centalta = PC.pc_centalta
        AND MP.mp_cuenta = PC.pc_cuenta
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    WHERE MP.mp_codmar = v_codmar
        AND PC.pc_fecacuser >= e_FechaInicio AND PC.pc_fecacuser <= e_FechaFin
        AND CU.cu_indsitcta = v_indsitcta;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cvisa_trjacts_2 TO 'admin'@'%';
