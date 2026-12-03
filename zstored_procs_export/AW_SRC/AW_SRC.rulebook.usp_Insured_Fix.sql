-- Database: AW_SRC
-- Schema: rulebook
-- Procedure: usp_Insured_Fix


CREATE PROCEDURE rulebook.usp_Insured_Fix
AS
--------------------------------------------------------------------------------
-- Procedure: rulebook.usp_Insured_Fix
--------------------------------------------------------------------------------
-- Fixes data immediately after it has loaded
--------------------------------------------------------------------------------
-- 2021-12-15 SAS Created for SD-157388
--                Cleans up the 7 rows with # in the AddressLine1 column
--------------------------------------------------------------------------------
BEGIN

    SET NOCOUNT ON;

    ----------------------------------------------------------------------------
    WITH src
      AS (
         -----------------------------------------------------------------------
         SELECT
             -------------------------------------------------------------------
                RecordEntryID,
                ----------------------------------------------------------------
                AddressLine2 = CONCAT('#', ISNULL(AddressLine2, AddressLine3)),
                ----------------------------------------------------------------
                AddressLine3 = City,
                City = Region,
                Region = Postcode,
                Postcode = [State],
                [State] = CountryThreeDigitCode,
                CountryThreeDigitCode = Telephone,
                Telephone = AltTelephone,
                AltTelephone = Fax,
                Fax = Email,
                Email = Latitude,
                Latitude = Longitude,
                Longitude = BatchUpdated,
                ----------------------------------------------------------------
                BatchUpdated = LEFT(TableModified, CHARINDEX('#', TableModified) - 1),
                ----------------------------------------------------------------
                TableModified = SUBSTRING(TableModified, --
                                          CHARINDEX('#', TableModified) + 1,
                                          LEN(TableModified))
           ---------------------------------------------------------------------
           FROM rulebook.Insured
          ----------------------------------------------------------------------
          WHERE Telephone = 'SGP'
    ----------------------------------------------------------------------------
    )
    ----------------------------------------------------------------------------
    UPDATE tgt
       -------------------------------------------------------------------------
       SET
        ------------------------------------------------------------------------
           AddressLine2 = src.AddressLine2,
           AddressLine3 = src.AddressLine3,
           City = src.City,
           Region = src.Region,
           Postcode = src.Postcode,
           [State] = src.[State],
           CountryThreeDigitCode = src.CountryThreeDigitCode,
           Telephone = src.Telephone,
           AltTelephone = src.AltTelephone,
           Fax = src.Fax,
           Email = src.Email,
           Latitude = src.Latitude,
           Longitude = src.Longitude,
           BatchUpdated = src.BatchUpdated,
           TableModified = src.TableModified
      ----------------------------------------------------------------------------
      FROM rulebook.Insured AS tgt
      JOIN src
        ON tgt.RecordEntryID = src.RecordEntryID;
--------------------------------------------------------------------------------
END;

