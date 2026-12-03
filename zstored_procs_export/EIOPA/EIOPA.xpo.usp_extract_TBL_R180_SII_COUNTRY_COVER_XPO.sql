-- Database: EIOPA
-- Schema: xpo
-- Procedure: usp_extract_TBL_R180_SII_COUNTRY_COVER_XPO


CREATE PROCEDURE xpo.usp_extract_TBL_R180_SII_COUNTRY_COVER_XPO (
	@awVersion INT,
	@awQuarter INT,
	@awYear INT
)
AS
	SET NOCOUNT ON
	SET ANSI_WARNINGS ON

	DECLARE @i930 XML
	DECLARE @i930a XML
	DECLARE @xmlOutput XML

	SET @i930 = (SELECT C013,C150,C010,C200,E100,F001,J301,J302,J303,J304,J305,Q254,W151,X100
				FROM xpo.TBL_R180_SII_COUNTRY_COVER_XPO
				WHERE AW_YEAR = @awYear
				AND AW_QUARTER = @awQuarter
				AND AW_VERSION = @awVersion
				FOR XML RAW('Recs_type_i930'))
	
	SET @i930a = (SELECT C007,C200,F001,J301,J302,J303,J304,J305,Q001,Q002,Q003,Q004,Q007,Q011
				FROM xpo.TBL_R180_SII_COUNTRY_COVER_XPO
				WHERE AW_YEAR = @awYear
				AND AW_QUARTER = @awQuarter
				AND AW_VERSION = @awVersion
				FOR XML RAW('Recs_type_i930a'))


	SET @xmlOutput = (SELECT @i930 AS "*", @i930a AS "*" FOR XML PATH(''));
	
	SELECT @xmlOutput
