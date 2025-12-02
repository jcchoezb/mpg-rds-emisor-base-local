DELIMITER $$
-- TARJETA PERSONALES OTROS    # DE TARJETAS ACTIVAS        sp_trjperotr_trjact_3
CREATE PROCEDURE sp_trjperotr_trjact_3 (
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
    WHERE MP.mp_fecalta <= FechaFin
        AND LEFT(MP.mp_pan, 6) = Bin
        AND MP.mp_feccadtar >= FechaInicio
        AND MP.mp_inddebcre IN ('1', '4', '5', '6')
        AND CU.cu_codestcta = '00'
        AND CU.cu_indsitcta = '0'
        AND MP.mp_codmar = '31'
        AND CU.cu_indctaemp = '0';
END$$
DELIMITER ;