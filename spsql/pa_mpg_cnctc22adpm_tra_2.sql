/****************************************************************************/
/*	Archivo:		    pa_mpg_cnctc22adpm_tra_2.sp                         */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cnctc22adpm_tra_2                            */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6546                                            */
/*	Disenado por:		Iroute (W.Aguirre)                                  */
/*	Fecha de escritura:	28/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*			                  IMPORTANTE                                    */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	                          PROPOSITO:	                                */
/* Proporciona Es el número de afiliaciones de actividad adquirente con     */
/*tarjetas de crédito de la marca MASTERCARD de EMISOR PROPIO (bines propios)*/ 
/*en comercios afiliados a Banco Bolivariano                                */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    28/Ago/2025  Iroute (W.Aguirre)     GPR-6546                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cnctc22adpm_tra_2;

DELIMITER $$
-- NCTC000022.ADPM    # de transacciones    
                                             
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cnctc22adpm_tra_2 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
	OUT s_total_operaciones INT
)
BEGIN
	DECLARE v_mensaje VARCHAR(500);
    DECLARE v_codmar VARCHAR(2);
    DECLARE v_clase VARCHAR(2);
    DECLARE v_indlocal VARCHAR(5);
	
	 -- Handler de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'CODMAR_MAST'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CLASE_CRE'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDLOCAL_LOC'  THEN pa_valor END)
    INTO v_codmar, v_clase, v_indlocal
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';
 
    -- Consulta principal
    SELECT COUNT(1)
    INTO s_total_operaciones	
    FROM DB_TC_ODS_EMI.adq_tc_m_pos_comer_mt PC
    INNER JOIN DB_TC_ODS_EMI.adq_t_operac_diaria_oa OA
        ON OA.oa_codent = PC.pc_codent
        AND OA.oa_codcom = PC.pc_codcom
        AND OA.oa_centalta = PC.pc_centalta
        AND OA.oa_cuenta = PC.pc_cuenta
    WHERE  PC.pc_codmar = v_codmar
        AND PC.pc_fechaaltaadq >= e_fecha_inicio AND PC.pc_fechaaltaadq <= e_fecha_fin 
        AND PC.pc_clase = v_clase
        AND OA.oa_indlocal = v_indlocal;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cnctc22adpm_tra_2 TO 'admin'@'%';
