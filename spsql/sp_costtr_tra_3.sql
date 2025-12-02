DELIMITER $$
-- COSTOS_DE_TECNOLOGIA    # DE TRANSACCIONES                                               sp_costtr_tra_3
CREATE PROCEDURE sp_costtr_tra_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE, 
    IN Bin VARCHAR(6)
)
BEGIN
    SELECT COUNT(DISTINCT op_secope)
    FROM emi_t_operacion_od
    WHERE op_fecfac BETWEEN FechaInicio AND FechaFin
        AND LEFT(op_pan, 6) = Bin
        AND op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215')
        AND op_indnorcor = '0'
        AND op_indmovanu = '0'
        AND op_indret = '0'
        AND op_inddebcre = '1';
END$$
DELIMITER ;