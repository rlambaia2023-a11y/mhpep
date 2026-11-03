CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare cid uuid; meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb); prof text;
begin
  if coalesce(meta->>'invite_code','') <> '' then
    perform public._join_clinic(new.id, meta->>'invite_code', meta->>'full_name', meta->>'council_number', meta->>'council_uf');
    return new;
  end if;
  if coalesce(meta->>'patient_code','') <> '' then
    perform public._link_patient(new.id, meta->>'patient_code');
    return new;
  end if;
  if coalesce(meta->>'book_slug','') <> '' then
    select id into cid from public.clinics where slug = lower(trim(meta->>'book_slug')) and public_booking;
    if cid is null then raise exception 'Clínica não encontrada para agendamento.' using errcode = 'P0001'; end if;
    perform public._self_patient(new.id, cid);
    return new;
  end if;

  prof := case when meta->>'profession' in ('odontologia','medicina','outra') then meta->>'profession' else 'odontologia' end;
  insert into public.clinics(name) values (coalesce(nullif(meta->>'clinic_name',''), 'Meu Consultório')) returning id into cid;
  insert into public.clinic_members(clinic_id, user_id, role, profession, full_name, council, council_number, council_uf)
  values (cid, new.id, 'owner', prof, coalesce(meta->>'full_name',''), case prof when 'medicina' then 'CRM' when 'odontologia' then 'CRO' else null end, meta->>'council_number', meta->>'council_uf');
  insert into public.insurances(clinic_id, name) values (cid, 'Particular');
  if prof = 'medicina' then
    insert into public.procedures(clinic_id, name, category, duration_min, material_cost, hour_cost, price) values
     (cid,'Consulta','Clínica médica',30,0,150,250),(cid,'Retorno','Clínica médica',20,0,150,0),(cid,'Teleconsulta','Clínica médica',30,0,150,200),
     (cid,'Eletrocardiograma','Exames',20,15,150,120),(cid,'Pequeno procedimento ambulatorial','Procedimentos',40,40,150,350),(cid,'Aplicação de medicação','Procedimentos',20,10,150,80);
    insert into public.document_templates(clinic_id, doc_type, title, content) values
     (cid,'atestado','Atestado médico','<p>Atesto, para os devidos fins, que o(a) paciente <b>{paciente}</b> foi atendido(a) nesta data e necessita de afastamento de suas atividades por ___ dia(s), a partir de hoje.</p><p>CID-10: ______ (incluído com autorização do paciente)</p>'),
     (cid,'atestado','Atestado de comparecimento','<p>Atesto que o(a) paciente <b>{paciente}</b> esteve em consulta médica nesta data, no período das ____ às ____ horas.</p>'),
     (cid,'exames','Exames laboratoriais de rotina','<p>Solicito:</p><ul><li>Hemograma completo</li><li>Glicemia de jejum</li><li>Hemoglobina glicada</li><li>Colesterol total e frações</li><li>Triglicerídeos</li><li>Creatinina</li><li>TSH</li></ul><p>Indicação clínica: check-up.</p>'),
     (cid,'carta','Encaminhamento a especialista','<p>Ao(À) colega especialista em __________,</p><p>Encaminho o(a) paciente <b>{paciente}</b> para avaliação e conduta.</p><p>Resumo: ____________________________________</p><p>Agradeço a atenção.</p>');
  else
    insert into public.procedures(clinic_id, name, category, duration_min, material_cost, hour_cost, price) values
     (cid,'Consulta / Avaliação','Clínica geral',30,5,120,150),(cid,'Teleconsulta odontológica','Clínica geral',30,0,120,120),(cid,'Profilaxia e raspagem supragengival','Periodontia',45,25,120,220),
     (cid,'Restauração em resina – 1 face','Dentística',40,35,120,250),(cid,'Restauração em resina – 2 faces','Dentística',50,45,120,320),
     (cid,'Exodontia simples','Cirurgia',40,30,120,280),(cid,'Tratamento endodôntico – unirradicular','Endodontia',60,60,120,750),
     (cid,'Tratamento endodôntico – multirradicular','Endodontia',90,90,120,1200),(cid,'Clareamento de consultório','Estética',90,180,120,900),
     (cid,'Coroa cerâmica','Prótese',60,450,120,1800),(cid,'Aplicação tópica de flúor','Prevenção',15,8,120,80);
    insert into public.document_templates(clinic_id, doc_type, title, content) values
     (cid,'receituario','Analgesia pós-exodontia','<p><b>Uso oral</b></p><p>1. Dipirona sódica 500 mg ———— 12 comprimidos<br>Tomar 1 comprimido de 6 em 6 horas, em caso de dor, por até 3 dias.</p>'),
     (cid,'receituario','Antibioticoterapia – amoxicilina','<p><b>Uso oral</b></p><p>1. Amoxicilina 500 mg ———— 21 cápsulas<br>Tomar 1 cápsula de 8 em 8 horas por 7 dias.</p>'),
     (cid,'receituario','Bochecho com clorexidina','<p><b>Uso tópico</b></p><p>1. Digluconato de clorexidina 0,12% ———— 1 frasco<br>Bochechar 15 mL por 1 minuto, de 12 em 12 horas, por 7 dias. Não engolir.</p>'),
     (cid,'atestado','Atestado de comparecimento','<p>Atesto, para os devidos fins, que o(a) paciente <b>{paciente}</b> esteve sob atendimento odontológico nesta data, no período das ____ às ____ horas.</p>'),
     (cid,'atestado','Afastamento','<p>Atesto que o(a) paciente <b>{paciente}</b> necessita de afastamento de suas atividades por ___ dia(s), a partir desta data, por motivo de tratamento odontológico.</p><p>CID: ______</p>'),
     (cid,'exames','Radiografia panorâmica','<p>Solicito:</p><p>• Radiografia panorâmica</p><p>Indicação clínica: avaliação geral.</p>');
  end if;
  return new;
end $function$;

