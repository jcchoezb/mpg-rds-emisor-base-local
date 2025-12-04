/****************************************************************************/
/*	Archivo:		    pa_mpg_ccontacto_cliente.sp                         */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_ccontacto_cliente                            */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6544                                            */
/*	Disenado por:		Iroute (D.López)                                    */
/*	Fecha de escritura:	27/Ago/2025                                         */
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
/*  Devuelve datos del contacto cliente                                     */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    27/Ago/2025  Iroute (D.López)        GPR-6544                      */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_ccontacto_cliente;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_ccontacto_cliente;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ccontacto_cliente(
  IN e_pan_tarjeta VARCHAR(22)
)
BEGIN
  DECLARE v_mensaje   VARCHAR(500);
  DECLARE v_identcli  VARCHAR(8);

  /* Handler de errores inesperados */
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
  END;

  /* Validación entrada */
  IF e_pan_tarjeta IS NULL OR CHAR_LENGTH(TRIM(e_pan_tarjeta)) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PAN inválido (nulo o vacío).';
  END IF;

  /* Obtención del cliente titular */
  SELECT mpt.mp_identcli
    INTO v_identcli
  FROM emi_t_medio_pago_tarjeta mpt
  WHERE mpt.mp_pan = e_pan_tarjeta
  LIMIT 1;

  IF v_identcli IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se encontró cliente para el PAN indicado.';
  END IF;

  SELECT
      p4.p4_tipdirecc                               AS tipo_direccion_cod,
      p4.p4_codpostal                               AS zona_postal,
      p4.p4_restodir                                AS resto_direccion,

      p4.p4_codpaisdir                              AS pais_cod,
      cat_pais.s_descripcion_banco                  AS pais_desc,

      p4.p4_codprov                                 AS provincia_cod,
      cat_prov.s_descripcion_banco                  AS provincia_desc,

      p4.p4_poblacion                               AS ciudad_nombre,
      cat_ciud.s_codigo                             AS ciudad_cod_catalogo,
      cat_ciud.s_descripcion_banco                  AS ciudad_desc_catalogo,

      p4.p4_fecalta                                 AS fecha_alta_dir,
      p4.p4_fecbaja                                 AS fecha_baja_dir
  FROM emi_t_cliente_direcciones p4
  LEFT JOIN emi_ods_catalogos cat_pais
         ON cat_pais.nombre_catalogo = 'PAIS'
        AND cat_pais.s_codigo = LPAD(p4.p4_codpaisdir, 3, '0')
  LEFT JOIN emi_ods_catalogos cat_prov
         ON cat_prov.nombre_catalogo = 'PROVINCIAS'
        AND cat_prov.s_codigo = CAST(p4.p4_codprov AS CHAR)
  LEFT JOIN emi_ods_catalogos cat_ciud
         ON cat_ciud.nombre_catalogo = 'CIUDAD'
        AND UPPER(cat_ciud.s_descripcion_banco) = UPPER(p4.p4_poblacion)
  WHERE p4.p4_identcli = v_identcli;

  SELECT
      r2.r2_tipmedio                                AS tipo_medio_cod,
      r2.r2_desclave                                AS valor,
      r2.r2_fecalta                                 AS fecha_alta_medio,
      r2.r2_fecbaja                                 AS fecha_baja_medio
  FROM emi_t_cliente_medio_com r2
  WHERE r2.r2_identcli = v_identcli;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccontacto_cliente TO 'admin'@'%';