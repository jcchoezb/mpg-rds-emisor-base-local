DELIMITER $$
-- TARJETAS PERSONALES VISA    # DE TARJETAS ACTIVAS                sp_trjpervisa_trjact_2   
CREATE PROCEDURE sp_trjpervisa_trjact_2 (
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
        AND MP.mp_codmar = '1'
        AND CU.cu_indctaemp = '0'
        AND LEFT(MP.mp_pan, 6) NOT IN ('404808', '451375', '498892', '422249');
END$$
DELIMITER ;