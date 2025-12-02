DELIMITER $$
-- TA01510000    # DE TARJETAS ACTIVADAS    sp_ta0151_trjacts_3
CREATE PROCEDURE sp_ta0151_trjacts_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE,
    IN Bin CHAR(6)
)
BEGIN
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
    WHERE PC.pc_fecacuser BETWEEN FechaInicio AND FechaFin
        AND CU.cu_indsitcta = '00'
        AND MP.mp_indsittar IN ('19', '20', '21', '22', '26')
        AND LEFT(MP.mp_pan, 6) = Bin;
END$$
DELIMITER ;