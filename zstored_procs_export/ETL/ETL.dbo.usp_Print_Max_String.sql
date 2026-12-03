-- Database: ETL
-- Schema: dbo
-- Procedure: usp_Print_Max_String


CREATE PROCEDURE [dbo].[usp_Print_Max_String]
(
 @psInput VARCHAR(MAX)
)
AS
/**********************************************************************************************************
* SP Name: usp_SSIS_Insert_Record_Counts_In_RecordLog
* Parameters:
	INPUT
	@psInput 
*  
* Purpose:	 
This procedure was created to properly print
nvarchar(max) since the print statement can
only handle NVARCHAR(4000), we break the
input down into 4000 byte blocks and print
upto the last linebreak before the 4000 byte cutoff
*              
* Example:	
* 
* Created By: rmotiani
* Created On: 07/21/2009
* Modified by:

*********************************************************************************************************/



BEGIN
 -- nothing we can do with null data
 IF (@psInput IS NULL) BEGIN
  RETURN;
 END;


 DECLARE @ReversedData NVARCHAR(MAX)
  ,@LineBreakIndex INT
  ,@SearchLength INT;

 -- if the search length is less than the first occurance
 -- of a line break, the data will be printed with a line break
 -- at the SearchLength position even though there should not be
 -- a break in the data there.
 SET @SearchLength = 4000;

 -- only loop while the input is greater than the search length
 WHILE (LEN(@psInput) > @SearchLength) BEGIN
  -- obtain and reverse the input upto the search length
  SET @ReversedData = LEFT(@psInput, @SearchLength);
  SET @ReversedData = REVERSE(@ReversedData);

  -- determine the position of the first line break for this piece of data
  SET @LineBreakIndex = CHARINDEX(CHAR(10) + CHAR(13), @ReversedData);

  -- print the input only showing data upto the line break
  -- the original linebreak will not be displayed
  PRINT LEFT(@psInput, @SearchLength - @LineBreakIndex + 1);

  -- resize the input removing the data that was displayed and the line break.
  SET @psInput = RIGHT(@psInput, LEN(@psInput) - @SearchLength + @LineBreakIndex - 1);
 END;

 -- if there is any data remaining, print it
 IF (LEN(@psInput) > 0) BEGIN
  PRINT @psInput;
 END;
END;


