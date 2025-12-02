DELIMITER $$
-- TARJETA DE CREDITO (COSTOS OPERATIVOS)    # DE TARJETA HABIENTES                         sp_trjcrd_trjhab_2
CREATE PROCEDURE sp_trjcrd_trjhab_2 (
    IN FechaCorte DATE, 
    IN FechaAlta DATE      
)
BEGIN
    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    WHERE MP.mp_codmar IN ('1', '2', '17', '31')
        AND MP.mp_fecalta <= FechaCorte
        AND MP.mp_feccadtar >= FechaAlta
        AND MP.mp_inddebcre = '1'
        AND CU.cu_codestcta = '00'
        AND CU.cu_indsitcta = '0';
END$$
DELIMITER ;