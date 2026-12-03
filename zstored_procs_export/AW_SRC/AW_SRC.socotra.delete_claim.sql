-- Database: AW_SRC
-- Schema: socotra
-- Procedure: delete_claim


CREATE PROCEDURE socotra.delete_claim @claimLocator VARCHAR(50)
AS
BEGIN

    SET NOCOUNT ON;
    --DECLARE @claimLocator VARCHAR (50) = '100416638'

	DELETE AW_SRC.socotra.subclaimpayments
    WHERE claimLocator = @claimLocator;

	DELETE AW_SRC.socotra.subclaimreserves
    WHERE subclaimLocator IN ( SELECT subclaimLocator FROM AW_SRC.socotra.subclaims WHERE claimLocator = @claimLocator);

	DELETE AW_SRC.socotra.subclaims
    WHERE claimLocator = @claimLocator;

    DELETE AW_SRC.socotra.claims
    WHERE claimLocator = @claimLocator;
    



END;
