/*
 * Licensed to the Apache Software Foundation (ASF) under one or more
 * contributor license agreements.  See the NOTICE file distributed with
 * this work for additional information regarding copyright ownership.
 * The ASF licenses this file to You under the Apache License, Version 2.0.
 */
package org.apache.tomee.tck.standalone.websocket;

import org.jboss.arquillian.core.api.annotation.Observes;
import org.jboss.arquillian.core.spi.LoadableExtension;
import org.jboss.arquillian.test.spi.event.suite.BeforeClass;

public class WebSocketTckExtension implements LoadableExtension {

    @Override
    public void register(final ExtensionBuilder builder) {
        builder.observer(NegativeDeploymentToleranceObserver.class);
        builder.observer(ClientExtensions.class);
    }

    /** Registers the TCK's extensions with the client container in this JVM before each test class. */
    public static class ClientExtensions {
        public void register(@Observes final BeforeClass event) {
            TckExtensions.register();
        }
    }
}
