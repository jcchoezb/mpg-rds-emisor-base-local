DELIMITER $$
-- TARJETAS PERSONALES UNION PAY    # DE TARJETAS               sp_trjperunip_trj_2
CREATE PROCEDURE sp_trjperunip_trj_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE
)
BEGIN
    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    WHERE MP.mp_codmar = '17'
        AND MP.mp_fecalta <= FechaFin
        AND MP.mp_feccadtar >= FechaInicio
        AND MP.mp_inddebcre IN ('1', '4', '5', '6')
        AND CU.cu_codestcta = '00'
        AND CU.cu_indsitcta = '0'
        AND CU.cu_indctaemp = '0'
        AND LEFT(MP.mp_pan, 6) != '626425';
END$$
DELIMITER ;