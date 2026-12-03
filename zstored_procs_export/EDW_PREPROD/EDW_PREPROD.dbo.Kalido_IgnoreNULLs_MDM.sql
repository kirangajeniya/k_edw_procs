-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_IgnoreNULLs_MDM

CREATE PROCEDURE dbo.Kalido_IgnoreNULLs_MDM
-- Controlling procedure for processing of custom cbe null values
--
	@@stagingtable		NVARCHAR(100),
	@@customtable		NVARCHAR(100),
	@@standardcolumns	NVARCHAR(4000),
	@@parentcolumns		NVARCHAR(4000),
	@@subtypesourcecolumns	NVARCHAR(4000),
	@@subtypetargetcolumns	NVARCHAR(4000),
	@@batch_id		NVARCHAR(100),
	@@istimevariant   	NVARCHAR(10) = 'FALSE'
AS

SET NOCOUNT ON

DECLARE @l_call_code		INT
DECLARE @l_return		INT


BEGIN TRAN

  SET @l_return = 0

  IF @@parentcolumns IS NOT NULL
  BEGIN
     -- Staging table not required, check column for $NOSUBJ
     IF @@istimevariant = 'TRUE'
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM_timvar NULL,@@customtable,@@parentcolumns,NULL,'$NOSUBJ',@@batch_id,'Y'
     END
     ELSE
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM NULL,@@customtable,@@parentcolumns,NULL,'$NOSUBJ',@@batch_id,'Y'
     END
  END
 
  IF @@standardcolumns IS NOT NULL
  BEGIN
     -- Staging table not required, check column for NULL
     IF @@istimevariant = 'TRUE'
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM_timvar NULL,@@customtable,@@standardcolumns,NULL,NULL,@@batch_id,'N'
     END
     ELSE
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM NULL,@@customtable,@@standardcolumns,NULL,NULL,@@batch_id,'N'
     END
  END

  IF @@subtypesourcecolumns IS NOT NULL
  BEGIN
     -- Pass the stagingtable, check column set to NULL but the cursor always defaults to NULL
     IF @@istimevariant = 'TRUE'
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM_timvar @@stagingtable,@@customtable,@@subtypesourcecolumns,@@subtypetargetcolumns,NULL,@@batch_id,'N'
     END
     ELSE
     BEGIN
        EXEC @l_call_code = dbo.Kalido_IgnoreNULLs_cols_MDM @@stagingtable,@@customtable,@@subtypesourcecolumns,@@subtypetargetcolumns,NULL,@@batch_id,'N'
     END
  END

COMMIT TRAN

