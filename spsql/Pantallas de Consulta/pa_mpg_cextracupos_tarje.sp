/****************************************************************************/
/*	Archivo:		    pa_mpg_cextracupos_tarje.sp                         */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cextracupos_tarje                            */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6544                                            */
/*	Disenado por:		Iroute (D.López)                                    */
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
/*                                                                          */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    28/Ago/2025  Iroute (D.López)        GPR-6544                      */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cextracupos_tarje;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cextracupos_tarje;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cextracupos_tarje(
  IN e_pan_tarjeta  VARCHAR(22),
  IN e_mes_consulta VARCHAR(6)  
)
BEGIN
  DECLARE v_mensaje VARCHAR(500);

  /* Handler de errores inesperados */
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
  END;

  /* Validaciones */
  IF e_pan_tarjeta IS NULL OR CHAR_LENGTH(TRIM(e_pan_tarjeta)) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PAN inválido (nulo o vacío).';
  END IF;

  IF e_mes_consulta IS NOT NULL 
     AND (CHAR_LENGTH(e_mes_consulta) <> 6 OR e_mes_consulta REGEXP '[^0-9]') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'e_mes_consulta debe ser YYYYMM (6 dígitos).';
  END IF;

  SELECT
      mpt.mp_pan                                         AS pan,
      DATE_FORMAT(mpt.mp_fecinicremes, '%Y-%m-%d')       AS fecha_desde,
      DATE_FORMAT(mpt.mp_fecfincremes,  '%Y-%m-%d')      AS fecha_hasta,
      mpt.mp_limcremestem                                AS cupo_temporal_mensual,
      mpt.mp_salautcremes                                AS saldo_autorizado_mensual,
      CASE
        WHEN CURDATE() > mpt.mp_fecfincremes THEN 'Vencido'
        WHEN mpt.mp_salautcremes >= mpt.mp_limcremestem THEN 'Totalmente Utilizado'
        WHEN CURDATE() BETWEEN mpt.mp_fecinicremes AND mpt.mp_fecfincremes THEN 'Vigente'
        ELSE 'Inactivo'
      END                                                AS estado
  FROM emi_t_medio_pago_tarjeta mpt
  WHERE mpt.mp_pan = e_pan_tarjeta
    AND (
          e_mes_consulta IS NULL
          OR e_mes_consulta BETWEEN DATE_FORMAT(mpt.mp_fecinicremes, '%Y%m')
                                AND DATE_FORMAT(mpt.mp_fecfincremes,  '%Y%m')
        );
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cextracupos_tarje TO 'admin'@'%';
