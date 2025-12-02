/****************************************************************************/
/*	Archivo:		    pa_mpg_ctb0165_tra_3.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_ctb0165_tra_3                                */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6546                                            */
/*	Disenado por:		Iroute (W.Aguirre)                                  */
/*	Fecha de escritura:	03/Sep/2025                                         */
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
/*	                          PROPOSITO:	                                  */
/* Cantidad de Transacciones por Anulación o cancelación de tarjetas débito */
/* /pago/crédito/electrónica/ prepago                                       */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    03/Sep/2025  Iroute (W.Aguirre)     GPR-6546                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_ctb0165_tra_3;

DELIMITER $$
-- TB01650000    # de transacciones (pa_mpg_ctb0165_tra_3)
                                              
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ctb0165_tra_3 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    IN e_bin VARCHAR(6)
)
BEGIN
    DECLARE v_mensaje VARCHAR(500);
    DECLARE v_indnorcor VARCHAR(10);
    DECLARE v_indmovanu VARCHAR(10);
    DECLARE v_indret VARCHAR(10);
    DECLARE v_inddebcre VARCHAR(25);

    -- obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'INDNORCOR_NOR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDMOVANU_NOR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDRET_NOR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_CRE'  THEN pa_valor END)
    INTO v_indnorcor, v_indmovanu, v_indret, v_inddebcre
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT COUNT(DISTINCT op_secope)
    FROM emi_t_operacion_od
    WHERE OP.op_tipofac = v_tipofac
      AND OP.op_tipofac = v_tipofac
      AND LEFT(op_pan, 6) = e_bin
      AND op_indnorcor = v_indnorcor
      AND op_indmovanu = v_indmovanu
      AND op_indret = v_indret
      AND op_inddebcre = v_inddebcre;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ctb0165_tra_3 TO 'admin'@'%';
