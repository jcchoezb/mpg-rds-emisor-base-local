/****************************************************************************/
/*  Archivo:           pa_mpg_cmast_trj_2.sp                                */
/*  Motor de Base:     MYSQL                                                */
/*  Base de datos:     DB_TC_ODS_EMI                                        */
/*  Aplicacion:        Migración CREDIMATIC                                 */
/*  Servidor:          AWS                                                  */
/*  Stored procedure:  pa_mpg_cmast_trj_2                                   */
/*  Procesamiento:     BATCH                                                */
/*  Ult.ControlTarea:  GPR-6546                                             */
/*  Disenado por:      Iroute (Wilson Aguirre)                              */
/*  Fecha de escritura:15/Sep/2025                                          */
/*  Ult.Referencia:    REF 1                                                */
/****************************************************************************/
/*                              IMPORTANTE                                  */
/*  "Este programa es parte de los paquetes bancarios propiedad de          */
/*  BANCO BOLIVARIANO S.A.                                                  */
/*  Su uso no autorizado queda expresamente prohibido asi como              */
/*  cualquier alteracion o agregado hecho por alguno de sus                 */
/*  usuarios sin el debido consentimiento por escrito de la                 */
/*  Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*                              PROPOSITO:                                  */
/*  Contar la cantidad de tarjetas distintas (mp_pan) activas dentro        */
/*  del rango de fechas proporcionado, filtrando por tipo de tarjeta,        */
/*  estado de cuenta y sin errores.                                          */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                    RATIONAL                     */
/*  1    15/Sep/2025 Iroute (Wilson Aguirre)   GPR-6546                     */
/*       Creación inicial del procedimiento                                  */
/****************************************************************************/
USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cmast_trj_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cmast_trj_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cmast_trj_2(
    IN e_FechaInicio DATE,
    IN e_FechaFin    DATE,
    OUT s_total_tarjetas INT
)
BEGIN
    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET s_total_tarjetas = -1;
    END;

    -- Variables de filtros
    DECLARE v_codmar CHAR(1) DEFAULT '2';
    DECLARE v_estcta CHAR(2) DEFAULT '00';
    DECLARE v_indsitcta CHAR(1) DEFAULT '0';
    DECLARE v_inddebcre_list VARCHAR(10) DEFAULT '1,4,5,6';

    -- Contar tarjetas distintas dentro del rango
    SELECT COUNT(DISTINCT MP.mp_pan)
    INTO s_total_tarjetas
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent    = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta   = CU.cu_cuenta
    WHERE MP.mp_codmar      = v_codmar
        AND MP.mp_fecalta   <= e_FechaInicio
        AND MP.mp_feccadtar >= e_FechaFin
        AND FIND_IN_SET(MP.mp_inddebcre, v_inddebcre_list)
        AND CU.cu_codestcta = v_estcta
        AND CU.cu_indsitcta = v_indsitcta;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cmast_trj_2 TO 'admin'@'%';
