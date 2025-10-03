 

 
Drop Table Reservations;
Drop Table DefClasses;
Drop Table Vols;
Drop Table Pilotes;
Drop Table Avions;
Drop Table Clients;


REM      CREATION  TABLE  AVIONS
REM    ______________________________________________________

Create Table Avions
(	NumAv	Number(4) constraint pk_avion Primary Key 
		constraint dom_num_avion check(NumAv between 100 and 999),
	NomAv	Varchar2(20) ,
	CapAv	Number(4) constraint dom_capav_avion check(CapAv>0),
	VilleAv	Varchar2(15)  
);
	
Create Trigger Format_Nom_Avions
before insert or update of NomAv,VilleAv on Avions for each row 
begin
	:new.NomAv := initcap(:new.NomAv);
	:new.VilleAv := initcap(:new.VilleAv);
end;
/


REM      CREATION  TABLE  PILOTES
REM    ______________________________________________________

Create  Table Pilotes
(	NumPil	Number(4) constraint pk_pilote Primary Key 
		constraint dom_num_pilote check(NumPil between 2000 and 5999),
	NomPil	Varchar2(20) constraint nn_nom_pilote NOT NULL ,
	NaisPil	Number(4) constraint dom_nais_pilote check(NaisPil>1900),
	VillePil Varchar2(15)   
);

Create Trigger Format_Nom_Pilotes
before insert or update of NomPil,VillePil on Pilotes for each row 
begin
	:new.NomPil := initcap(:new.NomPil);
	:new.VillePil := initcap(:new.VillePil); 
end; 
/


REM      CREATION  TABLE  CLIENTS
REM    ______________________________________________________

Create Table Clients
(	NumCl	Number(5) constraint pk_client Primary Key
		constraint dom_num_client check(NumCl between 1 and 1999),
	NomCl	Varchar2(20) ,
	NumRueCl Number(3) constraint dom_numrue_client check(NumRueCl > 0),
	NomRueCl Varchar2(50),
	CodePosteCl Number(5) constraint dom_codepostal_client check(CodePosteCl > 0),
	VilleCl Varchar2(15)  
);

Create Trigger Format_Nom_Clients
before insert or update of NomCl,VilleCl on Clients for each row 
begin
	:new.NomCl := initcap(:new.NomCl);
	:new.NomRueCl := initcap(:new.NomRueCl);
	:new.VilleCl := initcap(:new.VilleCl);
end;
/


REM      CREATION  TABLE  VOLS
REM    ______________________________________________________

Create Table Vols
(	NumVol	Varchar2(5) constraint pk_vol Primary Key 
		constraint dom_numvol_vol check(NumVol like 'V%' and substr(NumVol,2) between 100 and 9999),
	VilleD	Varchar2(15) constraint nn_villed_vol NOT NULL
		constraint dom_villed_vol check(VilleD = initcap(VilleD)),
	VilleA	Varchar2(15) constraint nn_villea_vol NOT NULL
		constraint dom_villea_vol check(VilleA = initcap(VilleA)),
	DateD	Date,
	DateA	Date,
	NumPil	Number(4) constraint pilote_ref_vol references Pilotes,
	NumAv	Number(4) constraint avion_ref_vol references Avions,
	CoutVol	Number(10) constraint dom_coutvol_vol check(CoutVol>0),
	Constraint dates_vol check(DateD < DateA),
	Constraint villes_vol check(VilleD != VilleA)  
);

Create Trigger Format_Nom_Vols
before insert or update of VilleD,VilleA on Vols for each row 
begin
	:new.VilleD := initcap(:new.VilleD);
	:new.VilleA := initcap(:new.VilleA);
end;
/


REM      CREATION  TABLE  DEFCLASSES
REM    ______________________________________________________

Create Table DefClasses
( 	NumVol	     VarChar2(5) constraint vol_ref_defclasse references Vols,
	Classe       Varchar2(12),
	CoeffPlace   Number(3,2)  constraint nn_coeffplace_defclasse NOT NULL
		     constraint dom_coeffplace_defclasse 
		     check(CoeffPlace between 0 and 1),
	CoeffPrix    Number(3,2)  constraint dom_coeffprix_defclasse
		     check(CoeffPrix >= 1),
	Constraint   quota check((CoeffPrix <= 2 and CoeffPlace <= 0.5)
				  or CoeffPrix > 2),
	constraint pk_defclasse Primary Key (NumVol,Classe) 
);

Create Trigger Format_Nom_DefClasses
before insert or update of Classe on DefClasses for each row 
begin
	:new.Classe := initcap(:new.Classe);
end;
/

REM      CREATION  TABLE  RESERVATIONS
REM    ______________________________________________________

Create Table Reservations
(	NumCl	Number(5) constraint client_ref_reservation references Clients,
	NumVol	Varchar2(5),
	Classe	Varchar2(12),
	NbPlaces	Number(4) constraint nn_nbplaces_reservation NOT NULL
			constraint dom_nbplaces_reservartion check(NbPlaces >0),
   	Constraint pk_reservation Primary Key (NumCl, NumVol, Classe),
   	Constraint classe_ref_reservation foreign key (NumVol,Classe) references 
DefClasses(NumVol,Classe)  
);

Create Trigger Format_Nom_Reservations
before insert or update of Classe on Reservations for each row 
begin
	:new.Classe := initcap(:new.Classe);
end;
/



REM --------------- Utilitaires -------------------------------

drop procedure change_date;
drop function date_courante;
drop table date_sys;

create table date_sys(datec date);

create function date_courante return date is dd date; 
begin
   select datec into dd from date_sys;
   return dd;
end;
/

create procedure change_date(dd date) is 
begin
   update date_sys set datec = dd;
   if sql%rowcount <> 1 then
       delete date_sys;
       insert into date_sys values(dd);
   end if;
end;
/


REM -------------- CONTRAINTES --------------------------------------

REM    CONTRAINTE 1
REM    ______________________________________________________

Create or replace trigger Contrainte1
after insert or update of NumVol,NbPlaces on Reservations 
for each row when (Old.NumVol is null or Old.NumVol != New.NumVol or Old.NbPlaces < New.NbPlaces) 
declare
   N integer;
begin
   select 1 into N from Vols
   where NumVol = :new.NumVol and date_courante > DateD;
   raise_application_error(-20001,'Contrainte 1 violée'); 
exception
   when no_data_found then null;
end;
/

REM    CONTRAINTE 2
REM    ______________________________________________________

Create or replace trigger Contrainte2
after delete or update of NumVol,NbPlaces on Reservations 
for each row when (New.NumVol is null or Old.NumVol != New.NumVol or Old.NbPlaces > New.NbPlaces) 
declare
   N integer;
begin
   select 1 into N from Vols
   where NumVol = :old.NumVol and date_courante between DateD and DateA;
   raise_application_error(-20002,'Contrainte 2 violée'); 
exception
   when no_data_found then null;
end;
/

REM    CONTRAINTE 3
REM    ______________________________________________________

REM Version non optimisée
REM ------------------------

Create or replace trigger Contrainte3
after insert or update of NumVol, Coeffplace on DefClasses 
declare
   N integer;
begin
   select 1 into N from DefClasses
   group by NumVol
   having Sum(CoeffPlace) > 1;
   raise too_many_rows;
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20003,'Contrainte 3 violée'); 
end; 
/

REM Version optimisée
REM ------------------------

Drop Table Temp_C3;
Create Table Temp_C3 (NewNumVol varchar2(5));

Create or replace trigger Remplir_TempC3 
after insert or update of NumVol, Coeffplace on DefClasses 
for each row when (Old.NumVol is null or Old.NumVol != New.NumVol or Old.Coeffplace < New.Coeffplace) 
begin
   insert into Temp_C3 values(:New.NumVol); 
end; 
/

Create or replace trigger Contrainte3
after insert or update of NumVol, Coeffplace on DefClasses 
declare 
   N integer;
begin
   select 1 into N from Temp_C3, DefClasses
   where NewNumVol = NumVol
   group by NumVol
   having Sum(CoeffPlace) > 1;
   raise too_many_rows;
exception
   when no_data_found then delete Temp_C3;
   when too_many_rows then raise_application_error(-20003,'Contrainte 3 violée'); 
end; 
/


REM    CONTRAINTE 4 et 5
REM    ______________________________________________________

REM Version non optimisée
REM ------------------------

Create or replace trigger Contrainte4et5 
after insert or update of NumPil, NumAv, DateD, DateA on Vols 
declare
   N integer;
begin
   select 1 into N from Vols V1, Vols V2
   where  V1.NumVol <> V2.NumVol
   and nvl(V2.DateA,V2.DateD) >= nvl(V1.DateD,V1.DateA) 
   and nvl(V1.DateA,V1.DateD) >= nvl(V2.DateD,V2.DateA)
   and (V2.NumPil=V1.NumPil or V2.NumAv=V1.NumAv); 
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20004,'Contrainte 4 ou 5 violée'); 
end; 
/

REM Version optimisée
REM ------------------------

Drop Table Temp_C4et5;
Create Table Temp_C4et5
(NumVol varchar2(5), NumPil number(4), NumAv Number(4), DateD date, DateA date);

Create or replace trigger Remplir_TempC4et5 
after insert or update of NumPil, NumAv, DateD, DateA on Vols 
for each row when ((New.NumPil is not null or New.NumAv is not null) and
                   (New.DateD is not null or New.DateA is not null)) 
begin
   insert into Temp_C4et5 values(:New.NumVol, :New.NumPil, :New.NumAv, :New.DateD, :New.DateA); 
end; 
/

Create or replace trigger Contrainte4et5 
after insert or update of NumPil, NumAv, DateD, DateA on Vols 
declare
   N integer;
begin
   select 1 into N from Temp_C4et5 V1, Vols V2
   where  V1.NumVol <> V2.NumVol
   and nvl(V2.DateA,V2.DateD) >= nvl(V1.DateD,V1.DateA)
   and nvl(V1.DateA,V1.DateD) >= nvl(V2.DateD,V2.DateA)
   and (V2.NumPil=V1.NumPil or V2.NumAv=V1.NumAv); 
   raise too_many_rows;
exception
   when no_data_found then delete Temp_C4et5;
   when too_many_rows then raise_application_error(-20004,'Contrainte 4 ou 5 violée'); 
end; 
/


REM    CONTRAINTE 6
REM    ______________________________________________________

REM Version non optimisée
REM ------------------------

Create or replace trigger Contrainte6_Reserv 
after insert or update of NumVol, Classe, Nbplaces on Reservations 
declare
   N integer;
begin
   select 1 into N from Reservations R1, Vols V
   where V.NumVol = R1.NumVol
   and (NumAv is null
       or
        NumAv in ( select NumAv from Avions, DefClasses D
		   where D.Classe = R1.Classe and D.NumVol=V.NumVol
		   and   nvl(CapAv*CoeffPlace,0) < ( select sum(NbPlaces) from Reservations R2
						     where  R2.NumVol = R1.NumVol and R2.Classe = R1.Classe)));
   raise too_many_rows;
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20006,'Contrainte 6 violée'); 
end; 
/

Create or replace trigger Contrainte6_Avion 
after update of NumAv,CapAv on Avions 
for each row when (Old.NumAv != New.NumAv or Old.CapAv > New.CapAv or New.CapAv is null) 
declare
   N integer;
begin
   select 1 into N from Vols V, DefClasses D
   where V.NumAv = :New.NumAv and V.NumVol = D.NumVol
   and nvl(:New.CapAv*CoeffPlace,0) < ( select sum(NbPlaces) from Reservations R
				        where R.NumVol=V.NumVol and R.Classe=D.Classe);
   raise too_many_rows;
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20006,'Contrainte 6 violée'); 
end; 
/

Create or replace trigger Contrainte6_Classe 
after update of NumVol, Classe, CoeffPlace on DefClasses 
for each row when (Old.NumVol != New.NumVol or Old.Classe != New.Classe or
		   Old.CoeffPlace > New.CoeffPlace or New.CoeffPlace is null) 
declare
   N integer;
begin
   select 1 into N from Vols V, Avions A
   where V.NumAv = A.NumAv and V.NumVol = :New.NumVol
   and nvl(CapAv*:New.CoeffPlace,0) < ( select sum(NbPlaces) from Reservations R
                                        where R.NumVol=V.NumVol and R.Classe=:New.Classe);
   raise too_many_rows;
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20006,'Contrainte 6 violée'); 
end; 
/

Create or replace trigger Contrainte6_Vol 
after update of NumVol, NumAv on Vols 
for each row when (Old.NumVol != New.NumVol or Old.NumAv != New.NumAv or New.NumAv is null) 
declare
   N integer;
begin
   select 1 into N from Reservations R, DefClasses D
   where R.NumVol = :New.NumVol and R.NumVol=D.NumVol and R.Classe=D.Classe
   group by R.NumVol, R.Classe, D.CoeffPlace
   having sum(NbPlaces) > (select nvl(CapAv*D.CoeffPlace,0) from Avions A
                           where A.NumAv=:New.NumAv);
   raise too_many_rows;
exception
   when no_data_found then null;
   when too_many_rows then raise_application_error(-20006,'Contrainte 6 violée'); 
end; 
/

REM Version optimisée
REM ------------------------

Drop Table Temp_C6;
Create Table Temp_C6 (NumVol varchar2(5), Classe varchar2(12));

Create or replace trigger Remplir_TempC6 
after insert or update of NumVol, Classe, Nbplaces on Reservations 
for each row when (Old.NumVol is null or Old.NumVol != New.NumVol or 
		   Old.Classe != New.Classe or Old.NbPlaces < New.NbPlaces) 
begin
   insert into Temp_C6 values(:New.NumVol, :New.Classe); 
end; 
/

Create or replace trigger Contrainte6_Reserv 
after insert or update of NumVol, Classe, Nbplaces on Reservations 
declare
   N integer;
begin
   select 1 into N from Temp_C6 R1, Vols V
   where V.NumVol = R1.NumVol
   and (NumAv is null
       or
        NumAv in ( select NumAv from Avions, DefClasses D
                   where D.Classe = R1.Classe and D.NumVol=V.NumVol
                   and   nvl(CapAv*CoeffPlace,0) < ( select sum(NbPlaces) from Reservations R2
                                                     where  R2.NumVol = R1.NumVol and R2.Classe = R1.Classe)));
   raise too_many_rows;
exception
   when no_data_found then delete Temp_C6;
   when too_many_rows then raise_application_error(-20006,'Contrainte 6 violée'); 
end; 
/

REM ----------------- AUTORISATIONS ----------------------------------

Grant Select on Pilotes to Public;
Grant Select on Avions to Public;
Grant Select on Clients to Public;
Grant Select on DefClasses to Public;
Grant Select on Vols to Public;
Grant Select on Reservations to Public;

Drop public synonym Pilotes ;
Drop public synonym Avions ;
Drop public synonym Clients ;
Drop public synonym Defclasses ;
Drop public synonym Vols ;
Drop public synonym Reservations ;

Create public synonym Pilotes for Pilotes; 
Create public synonym Avions for Avions; 
Create public synonym Clients for Clients; 
Create public synonym Defclasses for DefClasses; 
Create public synonym Vols for Vols; 
Create public synonym Reservations for Reservations;


spool off
