-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_load_TBL_R180_SII_CONTENT_OF_SUBMISSION_XPO


CREATE PROCEDURE xpo.usp_load_TBL_R180_SII_CONTENT_OF_SUBMISSION_XPO 
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	INSERT INTO xpo.TBL_R180_SII_CONTENT_OF_SUBMISSION_XPO
	        ( AW_INSERT_DATETIME ,
	          AW_VERSION ,
	          AW_ACCOUNTING_PERIOD ,
	          AW_QUARTER ,
	          AW_YEAR ,
	          A005 ,
	          C013 ,
	          C150 ,
	          C200 ,
	          E100 ,
	          E254 ,
	          F001 ,
	          F003 ,
	          J301 ,
	          J302 ,
	          J303 ,
	          J304 ,
	          J305 ,
	          P011 ,
	          P019 ,
	          P020 ,
	          P031 ,
	          P254 ,
	          X100 ,
	          W013 ,
	          O085 ,
	          O103 ,
	          O254 ,
	          C007 ,
	          O001 ,
	          O002 ,
	          O003 ,
	          O004 ,
	          O010
	        )
	VALUES  ( GETDATE() , -- AW_INSERT_DATETIME - datetime
	          0 , -- AW_VERSION - int
	          '' , -- AW_ACCOUNTING_PERIOD - varchar(6)
	          0 , -- AW_QUARTER - int
	          0 , -- AW_YEAR - int
	          '' , -- A005 - varchar(30)
	          '' , -- C013 - varchar(4)
	          '' , -- C150 - varchar(4)
	          '' , -- C200 - varchar(100)
	          0 , -- E100 - int
	          0 , -- E254 - int
	          '' , -- F001 - varchar(20)
	          '' , -- F003 - varchar(200)
	          '' , -- J301 - varchar(254)
	          '' , -- J302 - varchar(254)
	          '' , -- J303 - varchar(254)
	          '' , -- J304 - varchar(254)
	          '' , -- J305 - varchar(254)
	          '' , -- P011 - varchar(100)
	          '' , -- P019 - varchar(100)
	          '' , -- P020 - varchar(100)
	          '' , -- P031 - varchar(200)
	          0 , -- P254 - int
	          0 , -- X100 - int
	          '' , -- W013 - varchar(254)
	          '' , -- O085 - varchar(254)
	          '' , -- O103 - varchar(254)
	          '' , -- O254 - varchar(254)
	          '' , -- C007 - varchar(254)
	          '' , -- O001 - varchar(254)
	          '' , -- O002 - varchar(254)
	          '' , -- O003 - varchar(254)
	          '' , -- O004 - varchar(254)
	          ''  -- O010 - varchar(254)
	        )
