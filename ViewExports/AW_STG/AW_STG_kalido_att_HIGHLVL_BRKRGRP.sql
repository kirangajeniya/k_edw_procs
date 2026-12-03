
CREATE VIEW kalido.att_HIGHLVL_BRKRGRP
AS

    SELECT  distinct RBGCode COLLATE DATABASE_DEFAULT AS be_cd ,
            BrokerGroupRegion COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging..MAP_BROKER_GROUPS
	where BrokerGroupRegion is not null; 
    

