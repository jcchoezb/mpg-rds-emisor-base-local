DELIMITER $$
-- TA00700000    SALDO DE CAPITAL       sp_ta0070_saldocap_3
CREATE PROCEDURE sp_ta0070_saldocap_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE, 
    IN Bin CHAR(6)
)
BEGIN
    SELECT
        SUM(
            (CASE WHEN LC.lc_sig_saldiscre1 = '-' THEN LC.lc_saldiscre1 * -1 ELSE LC.lc_saldiscre1 END) +
            (CASE WHEN LC.lc_sig_saldiscrec1 = '-' THEN LC.lc_saldiscrec1 * -1 ELSE LC.lc_saldiscrec1 END) +
            COALESCE(RI.ri_imprec, 0)
        ) AS DeudaTotalCapital
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_limite_cuenta LC 
        ON MP.mp_cuenta = LC.lc_cuenta 
    LEFT JOIN emi_t_cuenta_medio_pago CU 
        ON MP.mp_cuenta = CU.cu_cuenta
    LEFT JOIN emi_t_desg_x_lin_ult_reci DR
        ON CU.cu_codent = DR.dr_codent
        AND CU.cu_centalta = DR.dr_centalta
        AND CU.cu_cuenta = DR.dr_cuenta
	LEFT JOIN emi_t_recibo_impagado RI
        ON CU.cu_codent = RI.ri_codent
        AND CU.cu_centalta = RI.ri_centalta
        AND CU.cu_cuenta = RI.ri_cuenta
    LEFT JOIN emi_t_operacion_od OP 
        ON MP.mp_codent = OP.op_codent
        AND MP.mp_centalta = OP.op_centalta
        AND MP.mp_cuenta = OP.op_cuenta
        AND MP.mp_pan = OP.op_pan
    WHERE
        MP.mp_processdate BETWEEN FechaInicio AND FechaFin
        AND LEFT(MP.mp_pan, 6) = Bin
        AND CU.cu_indcastaut <> 'F'
        AND (DR.dr_situarec IN ('0', '4', '5') OR DR.dr_situarec IS NULL) 
        AND OP.op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215');
END$$
DELIMITER ;