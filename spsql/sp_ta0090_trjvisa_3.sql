DELIMITER $$
-- TA00900000    # DE TARJETAS VISA ACTIVAS     sp_ta0090_trjvisa_3
CREATE PROCEDURE sp_ta0090_trjvisa_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE,
    IN Bin CHAR(6)
)
BEGIN
    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    LEFT JOIN emi_t_operacion_od OP 
        ON MP.mp_codent = OP.op_codent
        AND MP.mp_centalta = OP.op_centalta
        AND MP.mp_cuenta = OP.op_cuenta
        AND MP.mp_pan = OP.op_pan
    LEFT JOIN emi_t_concep_eco CE
        ON CE.ce_codent = OP.OP_codent
        AND CE.ce_numorden = OP.OP_numorden
        AND CE.ce_cuenta = OP.OP_cuenta
        AND CE.ce_pan = OP.OP_pan
    WHERE MP.mp_codmar = '1'
        AND MP.mp_fecalta <= FechaFin
        AND MP.mp_feccadtar >= FechaInicio
        AND MP.mp_inddebcre IN ('1', '4', '5', '6')
        AND CU.cu_codestcta = '00'
        AND CU.cu_indsitcta = '0'
        AND OP.op_tipofac = '502'
        AND CE.ce_codconeco = '502084'
        AND LEFT(MP.mp_pan, 6) = Bin;
END$$
DELIMITER ;