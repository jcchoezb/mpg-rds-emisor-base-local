DELIMITER $$
-- EMISION (OTROS COSTOS)    VOLUMEN DE FACTURACION TH Y ESTABLECIMIENTOS                   sp_emiot_vol_2
CREATE PROCEDURE sp_emiot_vol_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT SUM(op_impfac)
    FROM emi_t_operacion_od
    WHERE op_fecfac BETWEEN FechaInicio AND FechaFin
        AND op_inddebcre = '1'
        AND op_indnorcor = '0'
        AND op_indmovanu = '0'
        AND op_indret = '0'
        AND op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215');
END$$
DELIMITER ;