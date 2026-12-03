-- Database: AW_SRC
-- Schema: socotra
-- Procedure: delete_policy


CREATE PROCEDURE socotra.delete_policy @policyLocator VARCHAR(50)
AS
BEGIN

    SET NOCOUNT ON;
    --DECLARE @policyLocator VARCHAR (50) = '100011984'

    DELETE AW_SRC.socotra.bankrupt_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.civil_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.claims_declined_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.claims_incurred_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.criminal_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.driver_alcohol_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.driver_refused_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.driver_restricted_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.driver_traffic_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.exposureCharacteristics
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.exposureModifications
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.exposures
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.imposed_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.insolvent_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.modificationPolicyLocators
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.modifications
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.other_disclosure_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.perilCharacteristics
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.perilModifications
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.perils
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.policies
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.policyCharacteristics
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.vehicle_accessories_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.vehicle_attachments_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.vehicle_drivers_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.vehicle_interested_parties_group
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.vehicle_modifications_group
    WHERE policyLocator = @policyLocator;

    DELETE AW_SRC.socotra.policyPrices
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.exposurePrices
    WHERE policyLocator = @policyLocator;
    DELETE AW_SRC.socotra.perilPrices
    WHERE policyLocator = @policyLocator;

END;
