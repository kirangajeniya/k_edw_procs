
CREATE VIEW [dbo].[LOOKUP_PRODUCT_DEPT]
AS
    SELECT  be_id AS PRODDEPT_BE ,
            product_department_name COLLATE Latin1_General_CI_AI AS [Product Department Name] ,
            product_department_code COLLATE Latin1_General_CI_AI AS [Product Department Code]
    FROM    AW_EDW.legacy.product_departments WITH ( NOLOCK )
    where product_department_name <> 'ALL'
UNION 
    SELECT  old_be_id AS PRODDEPT_BE ,
            be_name COLLATE Latin1_General_CI_AI AS [Product Department Name] ,
            prod_dept_cd COLLATE Latin1_General_CI_AI AS [Product Department Code]
    FROM    EDW_PREPROD.cognos.att_plcy_prod_dept WITH ( NOLOCK )
	WHERE
		prod_dept_cd NOT IN
				 (	SELECT
		            product_department_code COLLATE Latin1_General_CI_AI AS [Product Department Code]
					FROM    AW_EDW.legacy.product_departments WITH ( NOLOCK )
					where product_department_name <> 'ALL'
				)
		AND prod_dept_cd NOT IN  ( 'ALL','AUTO', 'E&O',
                                                           'FAC', 'FIN', 'HO',
                                                           'MISC', 'MULT',
                                                           'OTHR', 'PROD',
                                                           'PROF', 'RCS',
                                                           'RICA', 'ROI',
                                                           'RPS', 'RPT', 'WC','NOOID' )



