-- Database: Sandbox
-- Schema: Statistical_Reporting
-- Procedure: usp_UPDATE_LOW_TOLERANCE_BY_ID




-- Create the procedure
CREATE     PROCEDURE [Statistical_Reporting].[usp_UPDATE_LOW_TOLERANCE_BY_ID]
(
    @ID INT              -- Input parameter for the ID
)
AS
BEGIN
    SET NOCOUNT ON;

    -- Update the LOWTOLERANCE, LOWTOLERANCEMARKEDBY, and LOWTOLERANCEUPDATEDDATE columns
    UPDATE [Statistical_Reporting].[VALIDATION_ERROR]
    SET 
        LOWTOLERANCE = 1,
        LOWTOLERANCEMARKEDBY = suser_name(),
        LOWTOLERANCEUPDATEDDATE = GETDATE() -- Current date and time
    WHERE 
        ID = @ID;

    -- Optionally, you can return the number of rows affected
    SELECT @@ROWCOUNT AS RowsAffected;
END;
