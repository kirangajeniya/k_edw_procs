-- Database: EIOPA
-- Schema: stg
-- Procedure: spImpClaimDiscountFactor


CREATE PROCEDURE [stg].[spImpClaimDiscountFactor]
(
	-- Add the parameters for the stored procedure here
	@ImportTable [stg].[dtClaimDiscountFactor] READONLY
)
AS
	/*****************************************************************************
	**		Name:	[amlg].[spImp*]
	**		Desc:	This proc imports data from files uploaded to the App
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2021-03-24	Colin Daley			Initial version
	******************************************************************************/
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from interfering with SELECT statements
	SET NOCOUNT ON;

	INSERT INTO [stg].[ClaimDiscountFactor]
	SELECT * FROM @ImportTable 
	
END
