-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_CustomCBE


CREATE PROCEDURE dbo.Kalido_CustomCBE
-- Controlling procedure for processing of custom cbe null values
--
	@@stagingtable		NVARCHAR(100),
	@@customtable		NVARCHAR(100),
	@@standardcolumns	NVARCHAR(4000),
	@@parentcolumns		NVARCHAR(4000),
	@@subtypesourcecolumns	NVARCHAR(4000),
	@@subtypetargetcolumns	NVARCHAR(4000),
	@@batch_id		NVARCHAR(100)
AS

SET NOCOUNT ON

DECLARE @l_call_code		INT
DECLARE @l_return		INT


BEGIN TRAN

  SET @l_return = 0
 
  IF @@standardcolumns IS NOT NULL
  BEGIN
     -- Staging table not required, check column for NULL
     EXEC @l_call_code = dbo.kalido_customcbe_cols NULL,@@customtable,@@standardcolumns,NULL,NULL,@@batch_id
  END

  IF @@parentcolumns IS NOT NULL
  BEGIN
     -- Staging table not required, check column for $NOOID
     EXEC @l_call_code = dbo.kalido_customcbe_cols NULL,@@customtable,@@parentcolumns,NULL,'$NOOID',@@batch_id
  END

  IF @@subtypesourcecolumns IS NOT NULL
  BEGIN
     -- Pass the stagingtable, check column set to NULL but the cursor always defaults to NULL
     EXEC @l_call_code = dbo.kalido_customcbe_cols @@stagingtable,@@customtable,@@subtypesourcecolumns,@@subtypetargetcolumns,NULL,@@batch_id
  END

COMMIT TRAN

