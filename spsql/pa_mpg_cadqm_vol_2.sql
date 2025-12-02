/****************************************************************************/
/*	Archivo:		pa_mpg_cadqm_vol_2.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:		Migración CREDIMATIC                          		*/
/*	Servidor: 		AWS                                           		*/
/*	Stored procedure:	pa_mpg_cadqm_vol_2                           		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-XXXX                                      		*/
/*	Disenado por:		Iroute (Wilson Aguirre)			      				*/
/*	Fecha de escritura:	23/Sep/2025                                   	*/
/*	Ult.Referencia:		REF 1                                         	*/
/****************************************************************************/
/*				IMPORTANTE                                    				*/
/*	"Este programa es parte de los paquetes bancarios propiedad de        	*/
/*	BANCO BOLIVARIANO S.A.                                                	*/
/*	Su uso no autorizado queda expresamente prohibido asi como            	*/
/*	cualquier alteracion o agregado hecho por alguno de sus               	*/
/*	usuarios sin el debido consentimiento por escrito de la               	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."       	*/
/****************************************************************************/
/*				PROPOSITO:													*/
/*	Calcular la diferencia de valores entre operaciones de tipo NOR y COR  */
/*	en adq_t_operac_diaria_op/oa dentro del rango de fechas proporcionado, */
/*	filtrando por tipo de transacción y sin errores.                       */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    23/Sep/2025  Iroute (Wilson Aguirre)   	GPR-XXXX                  */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cadqm_vol_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cadqm_vol_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE 
)
BEGIN
    -- Variables
    DECLARE v_indnorcor_nor   VARCHAR(1);
    DECLARE v_indnorcor_cor   VARCHAR(1);
    DECLARE v_indnorcor_all   VARCHAR(1);
    DECLARE v_inddebcre       VARCHAR(1);
    DECLARE v_codmar          VARCHAR(1);
    DECLARE v_mensaje         VARCHAR(255);

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'INDNORCOR_NOR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDNORCOR_COR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDNORCOR_ALL'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_CRE'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODMAR_MAST'  THEN pa_valor END)
    INTO v_indnorcor_nor, v_indnorcor_cor, v_indnorcor_all, v_inddebcre, v_codmar
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';   

    -- Cálculo de diferencia
    SELECT
        SUM(
            CASE 
                WHEN OP.op_indnorcor = v_indnorcor_cor THEN OA.oa_valorcons
                WHEN OP.op_indnorcor = v_indnorcor_nor THEN -OA.oa_valorcons
                ELSE 0
            END
        ) AS diferencia
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS_EMI.adq_t_operac_diaria_oa OA
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    WHERE op_fecfac >= e_FechaInicio 
      AND op_fecfac <= e_FechaFin
      AND OP.op_inddebcre = v_inddebcre
      AND (OP.op_inderror = '' OR OP.op_inderror IS NULL)
      AND FIND_IN_SET(OP.op_indnorcor, v_indnorcor_all)
      AND OP.op_codmar = v_codmar;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqm_vol_2 TO 'admin'@'%';
