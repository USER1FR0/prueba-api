package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.sf.Personas;
import com.proyecto.servicios.model.EliminaPersonaRequest;
import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.model.PersonaResponse;
import com.proyecto.servicios.model.PersonasRequest;
import com.proyecto.servicios.repositories.sf.PersonasRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PersonasServiceImplTest {

    @Mock private PersonasRepository personasRepository;
    @InjectMocks private PersonasServiceImpl service;

    private PersonasRequest req(String nombre) {
        PersonasRequest r = new PersonasRequest();
        r.setNombre(nombre);
        r.setApellidoP("Perez");
        r.setApellidoMaterno("Lopez");
        return r;
    }

    @Test
    void creaPersona_guardaYDevuelveExito() {
        PersonaResponse res = service.creaPersona(req("Juan"));
        assertEquals("Exito", res.getMensaje());
        verify(personasRepository).save(any(Personas.class));
    }

    @Test
    void eliminaPersona_existente_codigo0() {
        EliminaPersonaRequest r = new EliminaPersonaRequest();
        r.setNombre("Juan");
        when(personasRepository.findByNombre("Juan")).thenReturn(Optional.of(new Personas()));

        GenericResponse res = service.eliminaPersona(r);

        assertEquals(0, res.getCodigo());
        verify(personasRepository).delete(any(Personas.class));
    }

    @Test
    void eliminaPersona_inexistente_codigo1() {
        EliminaPersonaRequest r = new EliminaPersonaRequest();
        r.setNombre("Nadie");
        when(personasRepository.findByNombre("Nadie")).thenReturn(Optional.empty());

        GenericResponse res = service.eliminaPersona(r);

        assertEquals(1, res.getCodigo());
        verify(personasRepository, never()).delete(any());
    }

    @Test
    void actualizaPersona_existente_codigo0() {
        when(personasRepository.findByNombre("Juan")).thenReturn(Optional.of(new Personas()));
        GenericResponse res = service.actualizaPersona(req("Juan"));
        assertEquals(0, res.getCodigo());
        verify(personasRepository).save(any(Personas.class));
    }

    @Test
    void actualizaPersona_inexistente_codigo1() {
        when(personasRepository.findByNombre("Nadie")).thenReturn(Optional.empty());
        GenericResponse res = service.actualizaPersona(req("Nadie"));
        assertEquals(1, res.getCodigo());
        verify(personasRepository, never()).save(any());
    }
}
