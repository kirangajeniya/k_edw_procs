-- Database: EIOPA
-- Schema: stg
-- Procedure: spImpFutureInceptedPremium


CREATE PROCEDURE [stg].[spImpFutureInceptedPremium]
(
	-- Add the parameters for the stored procedure here
	@ImportTable [stg].[dtFutureInceptedPremium] READONLY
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

	INSERT INTO [stg].[FutureInceptedPremium]
	SELECT * FROM @ImportTable 
	
END
