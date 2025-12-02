DELIMITER $$
-- TARJETAS PERSONALES MASTERCARD    # DE TARJETAS ACTIVAS              sp_trjpermast_trjact_2  
CREATE PROCEDURE sp_trjpermast_trjact_2 (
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
    WHERE MP.mp_fecalta <= FechaFin
        AND MP.mp_feccadtar >= FechaInicio
        AND MP.mp_inddebcre IN ('1', '4', '5', '6')
        AND CU.cu_codestcta = '00'
        AND CU.cu_indsitcta = '0'
        AND MP.mp_codmar = '2'
        AND CU.cu_indctaemp = '0';
END$$
DELIMITER $$